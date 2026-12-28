"""Read-only viewer for the InfraShelf demo data. It runs no commands and calls no cloud."""

import json
from enum import Enum
from pathlib import Path

from fastapi import FastAPI
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from starlette.middleware.trustedhost import TrustedHostMiddleware

ROOT = Path(__file__).resolve().parent.parent
ENVIRONMENTS = ROOT / "terraform/stack/environments"
EVIDENCE = ROOT / "ui/data/evidence.json"
STATIC = ROOT / "ui/static"

app = FastAPI(title="InfraShelf", docs_url=None, redoc_url=None, openapi_url=None)
app.add_middleware(TrustedHostMiddleware, allowed_hosts=["localhost", "127.0.0.1"])


class Profile(str, Enum):
    dev = "dev"
    prod = "prod"


@app.middleware("http")
async def security_headers(request, call_next):
    response = await call_next(request)
    response.headers["Content-Security-Policy"] = "default-src 'self'"
    response.headers["X-Content-Type-Options"] = "nosniff"
    return response


def load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def profile_config(profile: Profile):
    return load(ENVIRONMENTS / f"{profile.value}.tfvars.json")


@app.get("/")
def index():
    return FileResponse(STATIC / "index.html")


@app.get("/api/profiles/{profile}")
def profile_detail(profile: Profile):
    return {"config": profile_config(profile), "resources": load(EVIDENCE)["plans"][profile.value]}


@app.get("/api/diff")
def diff():
    dev, prod = profile_config(Profile.dev), profile_config(Profile.prod)
    return [
        {"key": key, "dev": dev.get(key), "prod": prod.get(key), "changed": dev.get(key) != prod.get(key)}
        for key in sorted(dev.keys() | prod.keys())
    ]


@app.get("/api/evidence")
def evidence():
    data = load(EVIDENCE)
    return {key: data[key] for key in ("generated_at", "versions", "terraform_tests", "ansible_runs")}


app.mount("/static", StaticFiles(directory=STATIC), name="static")
