from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_linux_bootstrap_resumes_existing_project_directory():
    source = (ROOT / "scripts/bootstrap.sh").read_text(encoding="utf-8")
    assert 'if [[ -d "$DEST" ]]' in source
    assert '[恢复模式]' in source
    assert '跳过源码下载' in source
    assert 'flock -n 9' in source


def test_linux_bootstrap_retries_and_validates_source_archive():
    source = (ROOT / "scripts/bootstrap.sh").read_text(encoding="utf-8")
    assert '--retry 5 --retry-all-errors' in source
    assert 'codeload.github.com' in source
    assert "SuSu-DNS-Hosting-main/compose.yaml" in source


def test_install_retries_container_downloads_and_builds():
    source = (ROOT / "scripts/install.sh").read_text(encoding="utf-8")
    assert 'docker compose pull db pdns' in source
    assert 'docker compose build --pull api' in source
    assert 'docker compose logs --tail=100 db pdns api' in source


def test_python_package_download_has_retry_and_timeout():
    source = (ROOT / "app/Dockerfile").read_text(encoding="utf-8")
    assert '--retries 8 --timeout 30' in source


def test_windows_bootstrap_can_resume_existing_project():
    source = (ROOT / "scripts/bootstrap.ps1").read_text(encoding="utf-8")
    assert '[恢复模式]' in source
    assert 'for ($Attempt = 1; $Attempt -le 5; $Attempt++)' in source
    assert '$RelativeFiles' in source
    assert 'scripts/bootstrap.ps1' in source
    assert '.pre-bootstrap' in source
