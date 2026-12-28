#!/usr/bin/env python3
"""Convert a ComfyUI UI workflow (v0.4, with one level of subgraphs) to /prompt API format.
Usage: ui2api.py workflow.json object_info.json out_api.json
Widget values come from the saved workflow; links are resolved through subgraph inputs/outputs."""
import json, sys

wf = json.load(open(sys.argv[1]))
oi = json.load(open(sys.argv[2]))
subgraphs = {s["id"]: s for s in wf.get("definitions", {}).get("subgraphs", [])}
SKIP = {"MarkdownNote", "Note", "Reroute"}

def widget_input_names(ctype):
    info = oi[ctype]["input"]
    names = []
    order = oi[ctype].get("input_order") or {}
    for sect in ("required", "optional"):
        for name in order.get(sect, list(info.get(sect, {}).keys())):
            spec = info[sect][name]
            t = spec[0]
            opts = spec[1] if len(spec) > 1 and isinstance(spec[1], dict) else {}
            is_widget = isinstance(t, list) or t in ("INT", "FLOAT", "STRING", "BOOLEAN", "COMBO")
            if t == "COMBO" or isinstance(t, list):
                is_widget = True
            if is_widget and not opts.get("forceInput"):
                names.append(name)
                if opts.get("control_after_generate") or name in ("seed", "noise_seed") and t == "INT":
                    names.append(None)  # control_after_generate slot
    return names

api = {}
# top-level links: id -> (origin_id, origin_slot)
top_links = {l[0]: (l[1], l[2]) for l in wf["links"]}
top_nodes = {n["id"]: n for n in wf["nodes"]}

def node_widgets(n):
    wv = n.get("widgets_values")
    if isinstance(wv, dict):
        return wv
    return list(wv or [])

def add_node(n, prefix, resolve_input):
    ctype = n["type"]
    if ctype in SKIP or n.get("mode", 0) in (2, 4):
        return
    nid = prefix + str(n["id"])
    inputs = {}
    wv = node_widgets(n)
    wnames = widget_input_names(ctype)
    if isinstance(wv, dict):
        for k, v in wv.items():
            if k in wnames:
                inputs[k] = v
    else:
        wi = 0
        for name in wnames:
            if wi < len(wv):
                if name is not None:
                    inputs[name] = wv[wi]
            wi += 1
    for slot, inp in enumerate(n.get("inputs", [])):
        if inp.get("link") is None:
            continue
        src = resolve_input(inp["link"])
        if src is None:
            continue
        inputs[inp["name"]] = src
    api[nid] = {"class_type": ctype, "inputs": inputs, "_meta": {"title": n.get("title") or ctype}}

# resolve top-level source (origin) to [node, slot], expanding subgraph outputs
def resolve_top_origin(oid, oslot):
    n = top_nodes[oid]
    if n["type"] in subgraphs:
        sg = subgraphs[n["type"]]
        out = sg["outputs"][oslot]
        for l in sg["links"]:
            lid = l["id"] if isinstance(l, dict) else l[0]
            if lid in out["linkIds"]:
                o_id = l["origin_id"] if isinstance(l, dict) else l[1]
                o_slot = l["origin_slot"] if isinstance(l, dict) else l[2]
                return [f"{oid}:{o_id}", o_slot]
        return None
    return [str(oid), oslot]

for n in wf["nodes"]:
    if n["type"] in subgraphs:
        sg = subgraphs[n["type"]]
        inst = n
        sg_links = {}
        for l in sg["links"]:
            if isinstance(l, dict):
                sg_links[l["id"]] = (l["origin_id"], l["origin_slot"], l["target_id"], l["target_slot"])
            else:
                sg_links[l[0]] = (l[1], l[2], l[3], l[4])
        # instance widget values in order of subgraph inputs that are widgets
        inst_wv = list(inst.get("widgets_values") or [])
        inst_inputs = inst.get("inputs", [])
        sg_input_values = {}
        wi = 0
        for idx, sin in enumerate(sg["inputs"]):
            linked = None
            for ii in inst_inputs:
                if ii.get("name") == sin["name"] and ii.get("link") is not None:
                    linked = ii["link"]
            if linked is not None:
                oid, oslot = top_links[linked]
                sg_input_values[idx] = ("link", resolve_top_origin(oid, oslot))
            else:
                # widget value from instance
                val = inst_wv[wi] if wi < len(inst_wv) else None
                wi += 1
                sg_input_values[idx] = ("value", val)
        sg_nodes = {m["id"]: m for m in sg["nodes"]}

        def make_resolver(target_node):
            def resolve_input(link_id):
                o_id, o_slot, t_id, t_slot = sg_links[link_id]
                if o_id == -10:
                    kind, v = sg_input_values[o_slot]
                    if kind == "link":
                        return v
                    # constant from instance widget: write into the target widget
                    pending_consts.append((target_node, t_slot, v))
                    return None
                return [f"{inst['id']}:{o_id}", o_slot]
            return resolve_input

        for m in sg["nodes"]:
            pending_consts = []
            add_node(m, f"{inst['id']}:", make_resolver(m))
            key = f"{inst['id']}:{m['id']}"
            if key in api:
                for (tn, t_slot, v) in pending_consts:
                    api[key]["inputs"][tn["inputs"][t_slot]["name"]] = v
    else:
        def resolve_input(link_id, _n=n):
            oid, oslot = top_links[link_id]
            return resolve_top_origin(oid, oslot)
        add_node(n, "", resolve_input)

json.dump(api, open(sys.argv[3], "w"), indent=1)
print(json.dumps({k: v["class_type"] for k, v in api.items()}))
