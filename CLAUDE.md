# CLAUDE.md

## Project Overview

CooperBench is a multi-agent coordination benchmark that measures how well AI coding agents cooperate on parallel tasks with potential conflicts. It runs pairs of agents (or a solo agent) on feature implementation tasks across real open-source repositories and evaluates whether their patches merge successfully and pass tests.

## Tech Stack and Key Dependencies

- **Language**: Python 3.10+ (CI tests on 3.12 and 3.13)
- **Build system**: Hatchling (via `pyproject.toml`)
- **Package manager**: uv (lockfile: `uv.lock`); also supports pip
- **LLM routing**: litellm (supports OpenAI, Anthropic, Gemini, Vertex AI)
- **Execution backends**: Modal (default, cloud), Docker (local), GCP (cloud VMs via Batch)
- **Inter-agent communication**: Redis
- **Data validation**: Pydantic v2
- **CLI output**: Rich
- **Linting**: Ruff (check + format), mypy
- **Testing**: pytest, pytest-asyncio, pytest-cov
- **Pre-commit hooks**: mypy, trailing-whitespace, end-of-file-fixer, check-yaml, check-added-large-files, check-merge-conflict, debug-statements
- **Vendored dependencies**: OpenHands SDK packages (openhands-sdk, openhands-tools, openhands-workspace) in `src/cooperbench/agents/openhands_agent_sdk/`

## How to Build/Run/Test

```bash
# Install for development
pip install -e ".[dev]"
# Or with uv
uv pip install -e ".[dev]"

# Run benchmark (requires Modal/Docker/GCP backend + Redis for coop mode)
cooperbench run -n my-experiment -r llama_index_task -m gpt-4o
cooperbench run -n my-experiment -r llama_index_task -m gpt-4o --setting solo

# Evaluate results
cooperbench eval -n my-experiment

# Run tests (unit/smoke only - no external services needed)
pytest tests/ -v

# Run integration tests (require specific backends)
pytest tests/ -v --run-modal    # requires Modal account
pytest tests/ -v --run-docker   # requires local Docker
pytest tests/ -v --run-gcp      # requires GCP project + credentials

# Lint
ruff check src/cooperbench/
ruff format src/cooperbench/

# Type check
mypy src/cooperbench/
```

## Code Style and Conventions

- **Line length**: 120 characters (configured in `[tool.ruff]`)
- **Ruff rules**: E (pycodestyle), F (pyflakes), I (isort), UP (pyupgrade); E501 ignored (handled by formatter)
- **Import ordering**: isort with `cooperbench` as known first-party
- **Type hints**: Used throughout but mypy is configured permissively (`ignore_missing_imports = true`, many error codes disabled)
- **Docstrings**: Google-style with Args/Returns sections
- **Module docstrings**: Every module has a top-level docstring describing its purpose
- **Excluded from linting**: `src/cooperbench/agents/swe_agent/` (third-party) and `src/cooperbench/agents/openhands_agent_sdk/` (adapted from OpenHands)
- **Test style**: Class-based test grouping (e.g., `class TestSmoke`), uses pytest markers for backend-specific tests (`@pytest.mark.modal`, `@pytest.mark.docker`, `@pytest.mark.gcp`)
- **Async**: `asyncio_mode = "auto"` in pytest config

## Key Architecture Notes

### Entry Points
- **CLI**: `cooperbench.cli:main` (registered as both `cooperbench` and `coop` console scripts)
- **Python API**: `from cooperbench import run, evaluate`
- Three CLI subcommands: `config`, `run`, `eval`

### Core Modules (`src/cooperbench/`)
- **`runner/`** - Benchmark task execution
  - `core.py` - Main `run()` function, orchestrates parallel task execution with ThreadPoolExecutor
  - `tasks.py` - Task discovery from `dataset/` directory, subset loading
  - `coop.py` - Two-agent cooperative execution (agents work on separate features with messaging/git)
  - `solo.py` - Single-agent execution (one agent handles all features)
- **`eval/`** - Patch evaluation
  - `evaluate.py` - Main `evaluate()` function
  - `sandbox.py` - Sandbox-based test execution (`test_merged`, `test_solo`, `evaluate_merge`)
  - `runs.py` - Discover completed runs from `logs/`
  - `backends/` - Backend-specific evaluation (modal, docker, gcp) with common `base.py` interface
- **`agents/`** - Pluggable agent framework adapters
  - `registry.py` - Decorator-based registry (`@register("name")`, `get_runner("name")`)
  - `__init__.py` - `AgentResult` dataclass and `AgentRunner` Protocol
  - `mini_swe_agent_v2/` - **Default agent** (tool-calling, v2 protocol). Vendored from upstream mini-swe-agent v2.1.0 with CooperBench-specific additions (messaging + git connectors)
  - `mini_swe_agent/` - Legacy v1 agent (regex-based text parsing, available via `--agent mini_swe_agent`)
  - `swe_agent/` - SWE-agent adapter (third-party, excluded from linting)
  - `openhands_agent_sdk/` - OpenHands SDK adapter (vendored packages)
  - External agents loadable via `COOPERBENCH_EXTERNAL_AGENTS` env var
- **`infra/`** - Infrastructure (Redis connectivity)
- **`generation/`** - Prompt generation (`prompt.py`)
- **`config.py`** - Configuration management, GCP setup wizard
- **`utils.py`** - Shared utilities (Docker image naming, resource cleanup, Rich console)

### Dataset Structure (`dataset/`)
Each task lives under `dataset/<repo_name>/task<id>/` with:
- `setup.sh` / `Dockerfile` - Environment setup
- `run_tests.sh` - Test runner
- `feature1/`, `feature2/`, ... - Each contains `feature.md` (spec), `feature.patch` (gold), `tests.patch`
- `dataset/subsets/` - Predefined subsets (e.g., `lite.json`, `flash.json`)

### Output Structure (`logs/`)
Results saved to `logs/<run_name>/<setting>/<repo>/task<id>/features_<i>_<j>/` with `result.json`, agent trajectories, patches, and `eval.json`.

## Important File Paths

| Path | Description |
|------|-------------|
| `src/cooperbench/cli.py` | CLI entry point |
| `src/cooperbench/runner/core.py` | Main run orchestration |
| `src/cooperbench/eval/evaluate.py` | Main evaluation logic |
| `src/cooperbench/agents/__init__.py` | AgentResult/AgentRunner interfaces |
| `src/cooperbench/agents/registry.py` | Agent plugin registry |
| `src/cooperbench/runner/tasks.py` | Task discovery from dataset |
| `src/cooperbench/config.py` | Config management and GCP wizard |
| `src/cooperbench/utils.py` | Shared utilities |
| `src/cooperbench/__about__.py` | Version (`0.0.5`) |
| `pyproject.toml` | Project config, dependencies, tool settings |
| `.pre-commit-config.yaml` | Pre-commit hooks |
| `dataset/subsets/lite.json` | Lite subset definition |
| `tests/conftest.py` | Test fixtures, custom pytest markers |
| `.env.example` | Required environment variables template |

## Environment Variables

- `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GEMINI_API_KEY` - LLM provider keys (at least one required)
- `HF_TOKEN` - HuggingFace token (optional, for saving results)
- `COOPERBENCH_EXTERNAL_AGENTS` - Comma-separated module paths for external agent plugins
