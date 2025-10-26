
"""
nosql_json.py
A tiny JSON-based NoSQL utility for local use (no MongoDB required).

Usage examples (run in terminal from the folder containing this file):
  python nosql_json.py find catalog_products.json --filter '{"attributes.color":"black","attributes.size":"M"}' --limit 5
  python nosql_json.py insert reviews.json --doc '{"productSku":"SKU00001","userId":3,"rating":5,"title":"Great!","body":"Loved it","helpfulVotes":0}'
  python nosql_json.py update reviews.json --where '{"id":10}' --set '{"rating":4,"helpfulVotes":5}'
  python nosql_json.py delete reviews.json --where '{"id":10}'
  python nosql_json.py avg-rating reviews.json

Notes:
- Filters support dot-paths like "attributes.color".
- Files are updated in place.
"""
import sys, json, argparse, copy
from pathlib import Path

def get_by_path(d, path):
    cur = d
    for k in path.split("."):
        if isinstance(cur, dict) and k in cur:
            cur = cur[k]
        else:
            return None
    return cur

def match_filter(doc, flt):
    for k, v in flt.items():
        actual = get_by_path(doc, k)
        if actual != v:
            return False
    return True

def cmd_find(args):
    data = json.loads(Path(args.file).read_text(encoding="utf-8"))
    flt = json.loads(args.filter) if args.filter else {}
    res = [d for d in data if match_filter(d, flt)]
    if args.limit:
        res = res[:int(args.limit)]
    print(json.dumps(res, indent=2, ensure_ascii=False))

def cmd_insert(args):
    p = Path(args.file)
    data = json.loads(p.read_text(encoding="utf-8"))
    doc = json.loads(args.doc)
    data.append(doc)
    p.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
    print("Inserted 1 document.")

def cmd_update(args):
    p = Path(args.file)
    data = json.loads(p.read_text(encoding="utf-8"))
    where = json.loads(args.where)
    updates = json.loads(args.set)
    count = 0
    for d in data:
        if match_filter(d, where):
            for k, v in updates.items():
                # support dot-path updates
                parts = k.split(".")
                cur = d
                for part in parts[:-1]:
                    if part not in cur or not isinstance(cur[part], dict):
                        cur[part] = {}
                    cur = cur[part]
                cur[parts[-1]] = v
            count += 1
            if not args.multi:
                break
    p.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"Updated {count} document(s).")

def cmd_delete(args):
    p = Path(args.file)
    data = json.loads(p.read_text(encoding="utf-8"))
    where = json.loads(args.where)
    new = [d for d in data if not match_filter(d, where)]
    deleted = len(data) - len(new)
    p.write_text(json.dumps(new, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"Deleted {deleted} document(s).")

def cmd_avg_rating(args):
    p = Path(args.file)
    data = json.loads(p.read_text(encoding="utf-8"))
    sums = {}
    counts = {}
    for r in data:
        sku = r.get("productSku")
        rating = r.get("rating")
        if sku is None or rating is None:
            continue
        sums[sku] = sums.get(sku, 0) + float(rating)
        counts[sku] = counts.get(sku, 0) + 1
    result = [{"productSku": sku, "avgRating": round(sums[sku]/counts[sku], 2), "count": counts[sku]}
              for sku in sums]
    result.sort(key=lambda x: (-x["avgRating"], -x["count"], x["productSku"]))
    print(json.dumps(result[:10], indent=2, ensure_ascii=False))

def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd")

    ap_find = sub.add_parser("find")
    ap_find.add_argument("file")
    ap_find.add_argument("--filter")
    ap_find.add_argument("--limit")
    ap_find.set_defaults(func=cmd_find)

    ap_insert = sub.add_parser("insert")
    ap_insert.add_argument("file")
    ap_insert.add_argument("--doc", required=True)
    ap_insert.set_defaults(func=cmd_insert)

    ap_update = sub.add_parser("update")
    ap_update.add_argument("file")
    ap_update.add_argument("--where", required=True)
    ap_update.add_argument("--set", required=True)
    ap_update.add_argument("--multi", action="store_true")
    ap_update.set_defaults(func=cmd_update)

    ap_delete = sub.add_parser("delete")
    ap_delete.add_argument("file")
    ap_delete.add_argument("--where", required=True)
    ap_delete.set_defaults(func=cmd_delete)

    ap_avg = sub.add_parser("avg-rating")
    ap_avg.add_argument("file")
    ap_avg.set_defaults(func=cmd_avg_rating)

    args = ap.parse_args()
    if not hasattr(args, "func"):
        ap.print_help()
        return
    args.func(args)

if __name__ == "__main__":
    main()
