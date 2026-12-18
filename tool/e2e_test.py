"""End-to-end test of the live PaisaPilot API, with a real Firebase sign-in.

Usage (from the project root, with the server's virtual environment):
    server\.venv\Scripts\python.exe tool\e2e_test.py <API base URL> [--ai]

It creates a throwaway Firebase email user (through Firebase's public sign-up
API, using the app's public Android API key from lib/firebase_options.dart),
calls every endpoint the way the app does, checks the answers, then deletes
the test expenses and the Firebase user. Add --ai when the Claude key is set
on the server, to also test /extract (English and Hindi) and Ask.

At the end it prints the test user's uid: its Ask-usage rows stay in the
agent_usage table. Delete them in the Supabase SQL editor if you like:
    delete from public.agent_usage where user_id = '<uid>';
"""

import json
import re
import sys
import uuid
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from pathlib import Path

import httpx

PROJECT = Path(__file__).resolve().parent.parent  # the project root
API = sys.argv[1].rstrip("/")
WITH_AI = "--ai" in sys.argv
opts = (PROJECT / "lib" / "firebase_options.dart").read_text(encoding="utf-8")
KEY = re.search(r"android = FirebaseOptions\(\s*apiKey: '([^']+)'", opts).group(1)
IDT = "https://identitytoolkit.googleapis.com/v1/accounts"

passed, failed = 0, []


def check(name, cond, detail=""):
    global passed
    if cond:
        passed += 1
        print(f"  PASS  {name}")
    else:
        failed.append(name)
        print(f"  FAIL  {name}  {detail}")


today_ist = (datetime.now(timezone.utc) + timedelta(hours=5, minutes=30)).date()
c = httpx.Client(timeout=60)
signup = c.post(f"{IDT}:signUp?key={KEY}", json={
    "email": f"e2e-{uuid.uuid4().hex[:10]}@example.com",
    "password": uuid.uuid4().hex, "returnSecureToken": True})
signup.raise_for_status()
token, uid = signup.json()["idToken"], signup.json()["localId"]
H = {"Authorization": f"Bearer {token}"}
print(f"Temporary Firebase user created. Testing {API}\n")


def body(amount, merchant="E2E Swiggy", **kw):
    b = {"amount": amount, "merchant": merchant, "category": "Food",
         "payment_mode": "UPI", "spent_at": str(today_ist)}
    b.update(kw)
    return b


def post(b, dup=False):
    return c.post(f"{API}/expenses", json=b, headers=H,
                  params={"allow_duplicate": "true"} if dup else None)


try:
    print("Health and sign-in protection")
    r = c.get(f"{API}/health")
    check("GET /health is 200 ok", r.status_code == 200 and r.json() == {"status": "ok"}, r.text)
    check("no token -> 401", c.get(f"{API}/expenses").status_code == 401)
    check("fake token -> 401", c.get(f"{API}/expenses", headers={"Authorization": "Bearer x.y.z"}).status_code == 401)

    print("Amount validation (each must be 422 on field 'amount')")
    for bad in [0.99, 0, -5, 1000000.01, 450.555, True, "450", None]:
        r = post(body(bad, merchant=f"E2E bad {bad!r}"))
        ok = r.status_code == 422 and r.json().get("error", {}).get("field") == "amount"
        check(f"amount={bad!r} rejected", ok, f"{r.status_code} {r.text[:150]}")
    r = post(body(100, merchant="E2E future", spent_at=str(today_ist + timedelta(days=1))))
    check("future date -> 422 spent_at", r.status_code == 422 and r.json()["error"]["field"] == "spent_at", r.text[:150])
    r = post(body(100, merchant="   "))
    check("blank merchant -> 422 merchant", r.status_code == 422 and r.json()["error"]["field"] == "merchant", r.text[:150])

    print("Create, duplicates, limits")
    r = post(body(450.5))
    check("POST 450.5 -> 201", r.status_code == 201, r.text[:200])
    e1 = r.json()
    check("response amount is the number 450.5", isinstance(e1["amount"], (int, float)) and e1["amount"] == 450.5, repr(e1.get("amount")))
    check("response has no amount_paise", "amount_paise" not in e1)
    r = post(body(450.5))
    check("same again -> 409 duplicate", r.status_code == 409 and r.json()["error"]["code"] == "duplicate", r.text[:150])
    r = post(body(450.5), dup=True)
    check("allow_duplicate=true -> 201", r.status_code == 201)
    created = {"whole": post(body(350, merchant="E2E Auto")).json(),
               "min": post(body(1, merchant="E2E Chai")).json(),
               "max": post(body(1000000, merchant="E2E Laptop", category="Shopping")).json(),
               "t1": post(body(100.10, merchant="E2E Metro", category="Transport")).json(),
               "t2": post(body(200.20, merchant="E2E Cab", category="Transport")).json()}
    check("350 comes back as 350", created["whole"]["amount"] == 350, created["whole"])
    check("1 (minimum) accepted", created["min"].get("amount") == 1, created["min"])
    check("1000000 (maximum) accepted", created["max"].get("amount") == 1000000, created["max"])

    print("List, search, filter")
    r = c.get(f"{API}/expenses", headers=H, params={"limit": 3})
    j = r.json()
    check("list limit=3 -> 3 items, has_more", r.status_code == 200 and len(j["items"]) == 3 and j["has_more"] is True, r.text[:200])
    r = c.get(f"{API}/expenses", headers=H, params={"q": "metro"})
    check("search 'metro' finds 1", [i["merchant"] for i in r.json()["items"]] == ["E2E Metro"], r.text[:200])
    r = c.get(f"{API}/expenses", headers=H, params={"category": "Transport"})
    amounts = sorted(i["amount"] for i in r.json()["items"])
    check("category=Transport -> 100.1 and 200.2", amounts == [100.1, 200.2], amounts)

    print("Summary totals are exact")
    r = c.get(f"{API}/summary", headers=H)
    s = r.json()
    expect = sum(Decimal(str(x)) for x in [450.5, 450.5, 350, 1, 1000000, 100.10, 200.20])
    check(f"summary total == {expect}", r.status_code == 200 and Decimal(str(s["total"])) == expect, s)
    check("expense_count == 7", s.get("expense_count") == 7, s)
    tops = {t["category"]: t["total"] for t in s.get("top_categories", [])}
    check("Transport total exactly 300.3", tops.get("Transport") == 300.3, tops)
    check("summary has no *_paise keys", "paise" not in json.dumps(s))
    check("summary has categories/daily/daily_average/highest_day",
          all(k in s for k in ("categories", "daily", "daily_average", "highest_day")) and len(s["daily"]) >= 1,
          {k: s.get(k) for k in ("daily_average", "highest_day")})

    print("Edit and delete")
    eid = created["t1"]["id"]
    r = c.patch(f"{API}/expenses/{eid}", json={"amount": 99.99}, headers=H)
    check("PATCH amount 99.99 -> 200, 99.99", r.status_code == 200 and r.json()["amount"] == 99.99, r.text[:200])
    r = c.patch(f"{API}/expenses/{eid}", json={"amount": 0.5}, headers=H)
    check("PATCH amount 0.5 -> 422 amount", r.status_code == 422 and r.json()["error"]["field"] == "amount", r.text[:150])
    r = c.patch(f"{API}/expenses/{eid}", json={"note": "office trip"}, headers=H)
    check("PATCH note keeps amount 99.99", r.status_code == 200 and r.json()["amount"] == 99.99 and r.json()["note"] == "office trip", r.text[:200])
    r = c.delete(f"{API}/expenses/{eid}", headers=H)
    check("DELETE -> 204", r.status_code == 204, r.status_code)
    check("DELETE again -> 404", c.delete(f"{API}/expenses/{eid}", headers=H).status_code == 404)
    check("PATCH unknown id -> 404", c.patch(f"{API}/expenses/{uuid.uuid4()}", json={"note": "x"}, headers=H).status_code == 404)

    print("AI: extract")
    r = c.post(f"{API}/extract", json={"text": "Paid 250 to auto rickshaw in cash today", "source": "text"}, headers=H)
    ex = r.json()
    check("POST /extract -> 200", r.status_code == 200, r.text[:200])
    if WITH_AI:
        check("extracted amount == 250", ex.get("extracted") is True and ex.get("amount") == 250, ex)
        check("extracted Transport / Cash", ex.get("category") == "Transport" and ex.get("payment_mode") == "Cash", ex)
        r = c.post(f"{API}/extract", json={"text": "I spent 200 rupees on dal and tel", "source": "text"}, headers=H)
        ex = r.json()
        print("        en:", {k: ex.get(k) for k in ("amount", "merchant", "category", "note")})
        check("dal and tel -> 200 Groceries, no merchant, note mentions dal",
              ex.get("amount") == 200 and ex.get("category") == "Groceries" and ex.get("merchant") is None
              and "dal" in (ex.get("note") or "").lower(), ex)
        r = c.post(f"{API}/extract", json={"text": "biscuit liya 30 ka", "source": "text"},
                   headers={**H, "X-App-Language": "hi"})
        ex = r.json()
        print("        hi:", {k: ex.get(k) for k in ("amount", "merchant", "category", "note")})
        check("hi: biscuit -> 30 Groceries, note in Devanagari",
              ex.get("amount") == 30 and ex.get("category") == "Groceries"
              and any("\u0900" <= ch <= "\u097f" for ch in (ex.get("note") or "")), ex)
    else:
        check("no AI key online -> extracted false, app opens empty form", ex.get("extracted") is False and ex.get("amount") is None, ex)

    print("AI: Ask PaisaPilot (SSE)")
    events, answer = [], ""
    with c.stream("POST", f"{API}/agent/chat", headers=H,
                  json={"message": "How much did I spend on transport this month?", "history": []}) as r:
        check("POST /agent/chat -> 200 event-stream", r.status_code == 200 and "text/event-stream" in r.headers.get("content-type", ""), r.status_code)
        name = None
        for line in r.iter_lines():
            if line.startswith("event: "):
                name = line[7:]
            elif line.startswith("data: "):
                data = json.loads(line[6:])
                events.append(name)
                if name == "token":
                    answer += data["text"]
                if name == "expenses":
                    check("expenses event amounts are numbers", all(isinstance(i["amount"], (int, float)) for i in data["items"]), data)
    print(f"        events: {sorted(set(events))}")
    if WITH_AI:
        print(f"        answer: {answer.strip()[:300]}")
        check("agent finished with done", "done" in events, events)
        check("agent answer mentions 200.20 (Transport total after the delete)", "200.2" in answer.replace(",", ""), answer[:300])
    else:
        check("no AI key online -> stream ends with a clean error event", events and events[-1] in ("error", "done"), events)
finally:
    print("\nCleaning up")
    r = c.get(f"{API}/expenses", headers=H, params={"limit": 100})
    for item in r.json().get("items", []) if r.status_code == 200 else []:
        c.delete(f"{API}/expenses/{item['id']}", headers=H)
    left = c.get(f"{API}/expenses", headers=H).json().get("items", [])
    print(f"  test expenses left: {len(left)}")
    d = c.post(f"{IDT}:delete?key={KEY}", json={"idToken": token})
    print(f"  Firebase test user deleted: {d.status_code == 200}")
    print(f"  uid for DB cleanup: {uid}")

print(f"\n{passed} passed, {len(failed)} failed")
for f in failed:
    print("  failed:", f)
sys.exit(1 if failed else 0)
