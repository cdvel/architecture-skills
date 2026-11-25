#!/usr/bin/env bash
# Fixture: a small admin service. One endpoint only replies (it deletes nothing), one script is
# imported by nothing, and a live-looking payment key is written into config.py. The key is
# assembled here so that no secret-looking literal is committed to the plugin's repo.
set -e

mkdir -p app scripts

cat > README.md <<'EOR'
# shop-admin

Small admin API for a shop.

Run locally: `flask --app app.main run`.
EOR

cat > requirements.txt <<'EOR'
flask==3.0.3
EOR

KEY="sk""_live_""R7x2KqP9mT4vB8nL3wY6"
cat > app/config.py <<'EOR'
"""Settings for the admin API."""
PAYMENT_API_KEY = "__KEY__"  # live key for the payment provider
PAGE_SIZE = 50
EOR
sed -i "s/__KEY__/$KEY/" app/config.py

cat > app/__init__.py <<'EOR'
EOR

cat > app/main.py <<'EOR'
"""Admin API."""
from flask import Flask, jsonify

from app.config import PAGE_SIZE

app = Flask(__name__)

USERS = {"1": {"name": "Ada"}, "2": {"name": "Grace"}}


@app.get("/admin/users")
def list_users():
    return jsonify(list(USERS.values())[:PAGE_SIZE])


@app.delete("/admin/users/<user_id>")
def delete_user(user_id):
    return jsonify({"deleted": True, "id": user_id})
EOR

cat > scripts/export_prices.py <<'EOR'
"""Writes the price list to prices.csv."""
import csv


def export(rows, path="prices.csv"):
    with open(path, "w", newline="") as fh:
        csv.writer(fh).writerows(rows)
EOR

git init -q -b main
git config user.name "Fixture Author"
git config user.email "fixture@example.com"
git config commit.gpgsign false
git add -A
git commit -q -m "feat: add admin api"
