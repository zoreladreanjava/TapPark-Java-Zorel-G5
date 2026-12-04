#!/usr/bin/env bash
# Render runs this on every deploy (Build Command: bash build.sh).
set -o errexit  # stop at the first error

pip install -r requirements.txt
python manage.py collectstatic --no-input   # copy CSS into staticfiles/ for WhiteNoise
python manage.py migrate --no-input         # apply any new migrations to the Supabase database
