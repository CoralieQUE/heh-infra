#!/usr/bin/env bash
set -euo pipefail

REGION="us-east-1"
PREFIX="${1:-heh-coralie-tfstate}"
ENVIRONMENTS=("dev" "staging" "prod")

for ENV in "${ENVIRONMENTS[@]}"; do
  BUCKET_NAME="${PREFIX}-${ENV}"

  if aws s3api head-bucket --bucket "${BUCKET_NAME}" 2>/dev/null; then
    echo "Le bucket S3 ${BUCKET_NAME} existe déjà."
  else
    echo "Création du bucket S3 : ${BUCKET_NAME} dans ${REGION}..."
    aws s3api create-bucket \
      --bucket "${BUCKET_NAME}" \
      --region "${REGION}"
  fi

  echo "Sécurisation du bucket ${BUCKET_NAME}..."

  # 1. Blocage total de l'accès public
  aws s3api put-public-access-block \
    --bucket "${BUCKET_NAME}" \
    --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

  # 2. Activation du chiffrement par défaut côté serveur (AES-256)
  aws s3api put-bucket-encryption \
    --bucket "${BUCKET_NAME}" \
    --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

  # 3. Activation du versioning pour protéger l'historique du state
  aws s3api put-bucket-versioning \
    --bucket "${BUCKET_NAME}" \
    --versioning-configuration Status=Enabled

  echo "Bucket ${BUCKET_NAME} prêt et sécurisé."
done