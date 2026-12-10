# tp2devops
# TP2-DEV

A minimal **FastAPI** application built as part of the *Plateforme collaborative et intégration continue* lab (ISIMS – A.U. 2024-2025), used to practice collaborative work with GitLab (leader / dev1 / dev2 roles).

## Features

- `GET /` returns a simple JSON message confirming the app is running:

```json
{"message": "it works !"}
```
- `GET /greeting?name=X` returns a greeting with the developer name, the host name
  and the IP address of the machine running the app:

```json
{"message": "Hello, X", "developer": "Dev2", "hostname": "pc-name", "IP": "192.168.0.x"}
```

- `GET /addition?a=1&b=2` returns the sum of `a` and `b` and the developer name:

```json
{"result a+b=": 3, "developer": "Dev1"}
```

- `GET /soustraction?a=5&b=3` returns `a - b` *(added in TP3)*:

```json
{"result a-b=": 2, "developer": "Dev1"}
```

- `POST /multiply` and `POST /divide` with body `{"a": 4, "b": 2}` (dividing by 0 returns HTTP 400).
- `GET /items` lists the items, and `DELETE /remove/{id}` deletes one (unknown id returns HTTP 404).

## TP3 – Continuous Integration

### What was done

1. New feature on the branch `feature/soustraction-with-unit-tests`: the `/soustraction` endpoint.
2. Unit tests in `test_main.py` (FastAPI `TestClient`). There are 13 tests covering every endpoint
   and every error case.
3. Code coverage: **100 %** (it started at 67 % with a single test).
4. Code quality: **pylint 10.00/10** (it started at 6.80/10). The fixes were docstrings, an
   unused import and a missing final newline.
5. Everything is automated in a CI pipeline that runs on every push and pull request.

### Run the checks locally

```bash
pip install -r requirements.txt
pylint main.py test_main.py                                   # code quality (target 10/10)
pytest -v --junitxml=report.xml                               # unit tests + JUnit report
pytest -v --cov=. --cov-report term --cov-report xml:coverage.xml --cov-report html
# then open htmlcov/index.html to see the uncovered lines
```

### CI pipeline

The pipeline is defined in `.github/workflows/ci.yml` (GitHub Actions). The same pipeline for
GitLab is in `.gitlab-ci.yml`.

| Stage | Job | What it does |
|---|---|---|
| `code_quality` | `pylint` | Runs `pylint --fail-under=10 *.py` and fails if the score is below 10/10 |
| `test` | `run-test` | Runs pytest, publishes the JUnit XML report and saves `report.xml` as an artifact |
| `test` | `calculate-coverage` | Measures coverage, shows it in the run summary and saves `coverage.xml` + `htmlcov/` as artifacts |

The `test` jobs only start after `pylint` succeeds. A branch is merged into `main` through a
pull request only when the pipeline is green. That is continuous integration: the whole
application is checked automatically before every merge.

## Projet DevOps – DevSecOps (Semgrep, Trivy, OWASP ZAP)

Security is checked automatically in the same CI pipeline, after the tests. Every tool is a
gate: a serious finding turns the pipeline red and blocks the merge into `main`.

```
pylint → run-test + calculate-coverage → semgrep-sast + trivy-fs → build-image → trivy-image → zap-dast
```

| Stage | Job | Tool | What it checks | Fails on |
|---|---|---|---|---|
| sast | `semgrep-sast` | Semgrep 1.186.0 | Insecure patterns in the source code (rulesets `p/python`, `p/security-audit`, `p/secrets`, `p/dockerfile`) | any finding |
| sca | `trivy-fs` | Trivy 0.76.2 | Known CVEs in `uv.lock` / `requirements.txt`, leaked secrets, Dockerfile misconfigurations | fixable HIGH/CRITICAL |
| build | `build-image` | Docker | Builds the image from the `Dockerfile` | build error |
| image_scan | `trivy-image` | Trivy 0.76.2 | CVEs in the image (Debian packages + installed Python packages) | fixable HIGH/CRITICAL |
| dast | `zap-dast` | OWASP ZAP 2.17.0 | Starts the container and attacks every endpoint of `/openapi.json` | rules marked `FAIL` in `.zap/rules.tsv` |

Results: Semgrep and Trivy publish SARIF files to the **Security** tab (code scanning), the
Trivy image table and the ZAP report appear in the run summary, and the ZAP HTML/JSON reports
are saved as the `zap-report` artifact.

Problems found by the pipeline and fixed:

| Tool | Finding | Fix |
|---|---|---|
| Semgrep | `wildcard-cors`: `allow_origins=["*"]` | Origins read from `ALLOWED_ORIGINS` (default `http://localhost:3000`) |
| Trivy (fs) | certifi CVE-2026-144304 (CRITICAL), dnspython CVE-2026-128089 (HIGH) in `uv.lock` | `uv lock --upgrade-package certifi --upgrade-package dnspython` |
| Trivy (image) | 9 HIGH CVEs in the Debian base image (glibc, openssl, zstd) | `apt-get upgrade` in the `Dockerfile` |
| OWASP ZAP | `Cross-Origin-Resource-Policy Header Missing` (warning, 8 URLs) | Header `Cross-Origin-Resource-Policy: same-origin` added by the security-headers middleware |

The middleware also sets `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`,
`Cache-Control` and a strict CSP (added with the CORS fix; ZAP confirms them: 0 FAIL,
117 PASS). ZAP's remaining warning, *Private IP Disclosure*, is expected: `/greeting`
returns the server's IP address by design (TP2 requirement).

Run the image locally:

```bash
docker build -t tp2devops .
docker run -p 8000:8000 -e ALLOWED_ORIGINS=http://localhost:3000 tp2devops
```

## Prerequisites

- Python 3.10+
- Git
- PyCharm (recommended) with a local interpreter configured for this project

## Getting Started

### 1. Clone the repository

Use a GitLab **personal access token** for authentication:

```bash
git clone https://oauth2:<YOUR_PERSONAL_TOKEN>@gitlab.com/<group>/TP2-DEV.git
cd TP2-DEV
```

### 2. Create and activate a virtual environment

```bash
python -m venv venv

# Windows
venv\Scripts\activate

# Linux / macOS
source venv/bin/activate
```

### 3. Install dependencies

```bash
pip install -r requirements.txt
```

## Run the Application

```bash
uvicorn main:app --reload
```

The app is then available at: <http://127.0.0.1:8000>

## Test the Application

**In the browser:** open <http://127.0.0.1:8000/> — you should see:

```json
{"message": "it works !"}
```

**With curl:**

```bash
curl http://127.0.0.1:8000/
```

**Interactive API docs (auto-generated by FastAPI):**

- Swagger UI: <http://127.0.0.1:8000/docs>
- ReDoc: <http://127.0.0.1:8000/redoc>

## Project Structure

```
TP2-DEV/
├── main.py      # FastAPI application
└── README.md    # Project documentation
```

## Collaborative Workflow

| Role   | Responsibilities |
|--------|------------------|
| Leader | Creates the GitLab project, adds dev1 and dev2 as *Developer* members, writes the first app and README, pushes to GitLab |
| Dev1   | Verifies access, pulls the latest version, runs and tests the app |
| Dev2   | Verifies access, pulls the latest version, runs and tests the app |

Typical cycle:

```bash
git pull                      # get the latest version
# ... make changes ...
git add .
git commit -m "Describe your change"
git push
```

## Authors

- Leader: _your name_
- Dev1: _name_
- Dev2: _name_
