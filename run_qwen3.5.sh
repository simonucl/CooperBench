#!/bin/bash
set -e

# Activate conda env and load env vars
eval "$(/home/ec2-user/miniconda/bin/conda shell.bash hook)"
conda activate adpo
source .env

export HOSTED_VLLM_API_BASE="http://localhost:8000/v1"

SUBSET="flash"
CONCURRENCY=60
HAIKU_MODEL="openrouter/anthropic/claude-haiku-4.5"
HAIKU_BASE_NAME="haiku-4.5"

# ── qwen3.5-27b (thinking disabled) ─────────────────────────────────────────
MODEL_NAME="hosted_vllm/Qwen/Qwen3.5-27B"
MODEL_BASE_NAME="qwen3.5-27b"
AGENT_CONFIG="$(dirname "$0")/configs/qwen3.5_no_thinking.yaml"
echo "=== BASELINE: $MODEL_NAME ==="
cooperbench run --setting baseline -s $SUBSET -c $CONCURRENCY -m $MODEL_NAME --agent-config $AGENT_CONFIG -n "baseline-msa_v2-$MODEL_BASE_NAME-$SUBSET"
cooperbench run --setting solo    -s $SUBSET -c $CONCURRENCY -m $MODEL_NAME --agent-config $AGENT_CONFIG -n "solo-msa_v2-$MODEL_BASE_NAME-$SUBSET"
cooperbench run --setting coop    -s $SUBSET -c $CONCURRENCY -m $MODEL_NAME --agent-config $AGENT_CONFIG -n "coop-msa_v2-$MODEL_BASE_NAME-$SUBSET"