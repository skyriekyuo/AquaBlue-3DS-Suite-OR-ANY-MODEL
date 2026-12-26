#!/usr/bin/env python3
import os, json, urllib.request

def ask_gemini(prompt):
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        return "[SAGA-CT AI] Set GEMINI_API_KEY in Ubuntu (~/.bashrc) to activate live responses."
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={api_key}"
    sys_prompt = "You are the SAGA-CT Core assistant running inside Ubuntu-iOS Spatial OS. Keep responses concise, technical, and actionable."
    payload = {
        "system_instruction": {"parts": [{"text": sys_prompt}]},
        "contents": [{"parts": [{"text": prompt}]}]
    }
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST"
    )
    try:
        with urllib.request.urlopen(req, timeout=25) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            return data["candidates"][0]["content"]["parts"][0]["text"]
    except Exception as e:
        return f"[SAGA-CT AI Error] {e}"