from __future__ import annotations
import hmac, os, re
from typing import Literal
from urllib.parse import quote
import httpx
from fastapi import Depends, FastAPI, Header, HTTPException, Response
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field, field_validator

PDNS_URL=os.getenv("PDNS_API_URL","http://127.0.0.1:8081/api/v1").rstrip("/")
PDNS_KEY=os.getenv("PDNS_API_KEY","")
ADMIN_TOKEN=os.getenv("ADMIN_API_TOKEN","")
if len(ADMIN_TOKEN)<32: raise RuntimeError("ADMIN_API_TOKEN must be at least 32 characters")
if not PDNS_KEY: raise RuntimeError("PDNS_API_KEY must be set")
app=FastAPI(title="SuSu DNS Hosting API",version="0.1.0",docs_url="/api/docs")
app.mount("/static",StaticFiles(directory="static"),name="static")
ZONE_RE=re.compile(r"^(?=.{1,253}$)(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,63}\.?$")
TYPES={"A","AAAA","CNAME","MX","TXT","NS","SRV","CAA","PTR"}

async def require_admin(authorization: str|None=Header(default=None)):
    if not authorization or not authorization.startswith("Bearer "): raise HTTPException(401,"Missing bearer token")
    if not hmac.compare_digest(authorization[7:].strip(),ADMIN_TOKEN): raise HTTPException(401,"Invalid API token")

async def pdns(method,path="",**kwargs):
    try:
        async with httpx.AsyncClient(timeout=12) as client:
            r=await client.request(method,PDNS_URL+path,headers={"X-API-Key":PDNS_KEY,"Accept":"application/json"},**kwargs)
    except httpx.HTTPError as exc: raise HTTPException(503,"Authoritative DNS service unavailable") from exc
    if r.status_code>=400:
        try: detail=r.json().get("error",r.text[:300])
        except ValueError: detail=r.text[:300]
        raise HTTPException(r.status_code,"PowerDNS: "+str(detail))
    if r.status_code==204 or not r.content: return None
    return r.json()

def record_fqdn(record_name: str, zone_name: str) -> str:
    zone_name = zone_name.rstrip(".") + "."
    name = zone_name if record_name == "@" else (record_name if record_name.endswith(".") else record_name + "." + zone_name)
    if name != zone_name and not name.endswith("." + zone_name):
        raise ValueError("Record must belong to this zone")
    return name

class ZoneCreate(BaseModel):
    name:str=Field(min_length=3,max_length=254)
    nameservers:list[str]=Field(min_length=2,max_length=8)
    @field_validator("name")
    @classmethod
    def valid_zone(cls,v):
        v=v.strip().rstrip(".").lower()
        if not ZONE_RE.fullmatch(v): raise ValueError("Invalid fully qualified domain name")
        return v+"."
    @field_validator("nameservers")
    @classmethod
    def valid_ns(cls,values):
        out=[]
        for v in values:
            v=v.strip().rstrip(".").lower()
            if not ZONE_RE.fullmatch(v): raise ValueError("Invalid nameserver: "+v)
            out.append(v+".")
        if len(set(out))!=len(out): raise ValueError("Nameservers must be unique")
        return out

class RecordChange(BaseModel):
    name:str=Field(min_length=1,max_length=253)
    type:Literal["A","AAAA","CNAME","MX","TXT","NS","SRV","CAA","PTR"]
    ttl:int=Field(default=300,ge=60,le=86400)
    content:str=Field(min_length=1,max_length=4096)
    @field_validator("name")
    @classmethod
    def valid_name(cls,v):
        v=v.strip().lower()
        if any(c.isspace() for c in v) or "/" in v: raise ValueError("Invalid record name")
        if v!="@" and not re.fullmatch(r"[a-z0-9_*.-]{1,253}",v): raise ValueError("Invalid record name")
        return v
    @field_validator("content")
    @classmethod
    def valid_content(cls,v):
        v=v.strip()
        if "\n" in v or "\r" in v: raise ValueError("Record content must be one line")
        return v

@app.get("/")
async def index(): return FileResponse("static/index.html")

@app.get("/api/health")
async def health():
    try:
        await pdns("GET","/servers/localhost")
        return {"status":"ok","service":"susu-dns-api","authoritative_dns":"reachable"}
    except HTTPException:
        raise HTTPException(503,"Authoritative DNS service unavailable")

@app.get("/api/zones",dependencies=[Depends(require_admin)])
async def list_zones(): return await pdns("GET","/servers/localhost/zones")

@app.post("/api/zones",status_code=201,dependencies=[Depends(require_admin)])
async def create_zone(p:ZoneCreate):
    zone = await pdns("POST","/servers/localhost/zones",json={"name":p.name,"kind":"Native","nameservers":p.nameservers})
    soa_name = p.name
    soa_content = f"{p.nameservers[0]} hostmaster.{p.name} 1 10800 3600 604800 3600"
    await pdns("PATCH","/servers/localhost/zones/"+quote(soa_name,safe=""),json={"rrsets":[{"name":soa_name,"type":"SOA","ttl":3600,"changetype":"REPLACE","records":[{"content":soa_content,"disabled":False}]}]})
    return zone

@app.get("/api/zones/{zone_id}",dependencies=[Depends(require_admin)])
async def get_zone(zone_id:str): return await pdns("GET","/servers/localhost/zones/"+quote(zone_id,safe=""))

@app.delete("/api/zones/{zone_id}",status_code=204,dependencies=[Depends(require_admin)])
async def delete_zone(zone_id:str):
    await pdns("DELETE","/servers/localhost/zones/"+quote(zone_id,safe=""))
    return Response(status_code=204)

@app.patch("/api/zones/{zone_id}/records",dependencies=[Depends(require_admin)])
async def change_record(zone_id:str,p:RecordChange):
    path="/servers/localhost/zones/"+quote(zone_id,safe="")
    zone=await pdns("GET",path)
    zone_name=zone.get("name","").lower()
    try: name=record_fqdn(p.name,zone_name)
    except ValueError as exc: raise HTTPException(400,str(exc)) from exc
    await pdns("PATCH",path,json={"rrsets":[{"name":name,"type":p.type,"ttl":p.ttl,"changetype":"REPLACE","records":[{"content":p.content,"disabled":False}]}]})
    return {"status":"updated","name":name,"type":p.type}
@app.delete("/api/zones/{zone_id}/records",dependencies=[Depends(require_admin)])
async def delete_record(zone_id:str,name:str,type:Literal["A","AAAA","CNAME","MX","TXT","NS","SRV","CAA","PTR"]):
    if name!="@" and not re.fullmatch(r"[a-zA-Z0-9_*.-]{1,253}",name):
        raise HTTPException(400,"Invalid record name")
    path="/servers/localhost/zones/"+quote(zone_id,safe="")
    zone=await pdns("GET",path)
    try: fqdn=record_fqdn(name.lower(),zone.get("name","").lower())
    except ValueError as exc: raise HTTPException(400,str(exc)) from exc
    await pdns("PATCH",path,json={"rrsets":[{"name":fqdn,"type":type,"changetype":"DELETE"}]})
    return {"status":"deleted","name":fqdn,"type":type}
