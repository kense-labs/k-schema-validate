namespace schema_validate;
import std;
import .internal.rule_val;
import json; import .internal.rule_utf8;
inline fn validate_diagnostic(code: i64) -> const u8[:] {
    if code == 0 { return "ok"; } if code == 1 { return "invalid document"; } if code == 2 { return "unsupported constraint"; }
    if code == 3 { return "unresolved or cyclic reference"; } if code == 4 { return "schema size or depth limit"; }
    if code == 5 { return "wrong type"; } if code == 6 { return "required field missing"; } if code == 7 { return "unknown field"; } return "constraint violation";
}
fn decode(p: rule_val::Pool&, text: const u8[:]) -> i64 {
    if text.len == 0 || text.len > 1048576 || contains(text, 0) || !rule_utf8::valid(text) { return -1; }
    var level = 0; var quoted = false; var escape = false;
    for c in text {
        if quoted { if escape { escape = false; } else if c == 92 { escape = true; } else if c == 34 { quoted = false; } else if c < 32 { return -1; } }
        else if c == 34 { quoted = true; } else if c == 123 || c == 91 { level += 1; if level > 64 { return -1; } }
        else if c == 125 || c == 93 { level -= 1; if level < 0 { return -1; } }
    }
    if level != 0 || quoted { return -1; }
    let root, err = rule_val::parse_json(p, text); return root;
}
fn child(base: const u8[:], key: const u8[:]) -> u8[..4097] {
    var out = str(base, "/"); for c in key { if c == 47 { out.append("~1"); } else if c == 126 { out.append("~0"); } else { out.push(c); } } var result: u8[..4097] = out[..min(out.len, 4097)]; return result;
}
fn at(path: u8[>..]&, base: const u8[:], code: i64) -> i64 { path.clear(); path.append(base); return code; }
fn kind(p: const rule_val::Pool&, id: i64) -> i32 { if id < 0 { return -1; } return p.vals[id].kind; }
fn matches(t: const u8[:], k: i32) -> bool {
    if t == "string" { return k == 4; } if t == "integer" { return k == 2; } if t == "number" { return k == 2 || k == 3; }
    if t == "boolean" { return k == 1; } if t == "array" { return k == 5; } if t == "object" { return k == 6; } return false;
}
fn allowed(k: const u8[:], t: const u8[:]) -> bool {
    if k == "type" || k == "nullable" || k == "description" || k == "title" || k == "$defs" || k == "definitions" { return true; }
    if t == "object" { return k == "required" || k == "properties" || k == "additionalProperties"; }
    if t == "array" { return k == "items" || k == "minItems" || k == "maxItems"; }
    if t == "integer" { return k == "minimum" || k == "maximum" || k == "format"; }
    if t == "string" { return k == "enum" || k == "minLength" || k == "maxLength"; }
    return false;
}
fn bounds(p: const rule_val::Pool&, id: i64, lo: const u8[:], hi: const u8[:], positive: bool) -> bool {
    let a = rule_val::obj_get(p, id, lo); let b = rule_val::obj_get(p, id, hi);
    for x in [a, b] { if x >= 0 && (kind(p, x) != 2 || (positive && p.vals[x].ival < 0)) { return false; } }
    return a < 0 || b < 0 || p.vals[a].ival <= p.vals[b].ival;
}
recursive fn emit(p: const rule_val::Pool&, root: i64, id: i64, base: const u8[:], stack: i64[>..]&, out: u8[>..]&, path: u8[>..]&) -> i64 {
    if kind(p, id) != 6 { return at(path, base, 1); }
    for old in stack { if old == id { return at(path, base, 3); } }
    if stack.len >= 30 || out.len > 1048576 || base.len > 4096 { return at(path, base, 4); }
    stack.push(id); defer stack.pop();
    if rule_val::obj_has(p, id, "$ref") {
        let ref = rule_val::obj_get_str(p, id, "$ref"); let prefix, tail, sep = split_once(ref, 47); let scope, name, ok = split_once(tail, 47);
        if !sep || !ok || contains(name, 47) || prefix != "#" || (scope != "$defs" && scope != "definitions") || name.len == 0 || contains(name, 126) { return at(path, child(base, "$ref"), 3); }
        let target = rule_val::obj_get(p, rule_val::obj_get(p, root, scope), name);
        if target < 0 { return at(path, child(base, "$ref"), 3); }
        let limit = if id == root && rule_val::obj_has(p, root, scope) { 2 } else { 1 };
        if p.vals[id].count != limit { return at(path, base, 2); }
        return emit(p, root, target, ref, stack, out, path);
    }
    let t = rule_val::obj_get_str(p, id, "type");
    if t != "string" && t != "number" && t != "integer" && t != "boolean" && t != "array" && t != "object" { return at(path, child(base, "type"), 2); }
    if !bounds(p, id, "minimum", "maximum", false) || !bounds(p, id, "minLength", "maxLength", true) || !bounds(p, id, "minItems", "maxItems", true) { return at(path, base, 2); }
    var entry = p.vals[id].first; var comma = false; out.push(123);
    while entry >= 0 {
        let e = p.entries[entry]; entry = e.next; let k = rule_val::sget(p, e.key); let v = e.val;
        let here = child(base, k); let typ = kind(p, v);
        if !allowed(k, t) { return at(path, here, 2); }
        if k == "description" || k == "title" { if typ != 4 { return at(path, here, 1); } continue; }
        if k == "$defs" || k == "definitions" { if id != root || typ != 6 { return at(path, here, 2); } continue; }
        if comma { out.push(44); } comma = true; json::format_string(out, k); out.push(58);
        if k == "properties" {
            if typ != 6 { return at(path, here, 1); }
            out.push(123); var field = p.vals[v].first;
            while field >= 0 {
                let prop = p.entries[field]; let key = rule_val::sget(p, prop.key);
                json::format_string(out, key); out.push(58);
                let code = emit(p, root, prop.val, child(here, key), stack, out, path); if code != 0 { return code; }
                field = prop.next; if field >= 0 { out.push(44); }
            }
            out.push(125);
        } else if k == "items" || (k == "additionalProperties" && typ != 1) {
            let code = emit(p, root, v, here, stack, out, path); if code != 0 { return code; }
        } else {
            if k == "nullable" && typ != 1 { return at(path, here, 1); }
            if k == "format" && rule_val::as_str(p, v) != "int64" { return at(path, here, 2); }
            if k == "enum" || k == "required" {
                if typ != 5 || p.vals[v].count > 256 || (k == "enum" && p.vals[v].count == 0) { return at(path, here, 2); }
                var a = p.vals[v].first;
                while a >= 0 {
                    if kind(p, p.entries[a].val) != 4 { return at(path, here, 2); }
                    let name = rule_val::as_str(p, p.entries[a].val); var b = p.entries[a].next;
                    while b >= 0 { if rule_val::as_str(p, p.entries[b].val) == name { return at(path, here, 2); } b = p.entries[b].next; }
                    a = p.entries[a].next;
                }
            }
            rule_val::to_json(p, v, out);
        }
        if out.len > 1048576 { return at(path, base, 4); }
    }
    out.push(125); return 0;
}
fn emit_validator(schema: const u8[:], out: u8[>..]&, path: u8[>..]&) -> i64 {
    var p = rule_val::Pool { .. }; let root = decode(p, schema); var stack: i64[>..] = []; var plan = str("");
    let code = emit(p, root, root, "#", stack, plan, path); if code != 0 { return code; }
    if plan.len > 1048576 { return at(path, "#", 4); }
    out.clear(); out.append(plan); path.clear(); return 0;
}
fn in_range(p: const rule_val::Pool&, id: i64, n: i64, lo: const u8[:], hi: const u8[:]) -> bool {
    let a = rule_val::obj_get(p, id, lo); let b = rule_val::obj_get(p, id, hi);
    return (a < 0 || n >= p.vals[a].ival) && (b < 0 || n <= p.vals[b].ival);
}
fn index_path(base: const u8[:], index: i64) -> u8[..4097] { return child(base, str(index)); }
recursive fn run_rule(p: const rule_val::Pool&, id: i64, v: i64, base: const u8[:], path: u8[>..]&) -> i64 {
    if base.len > 4096 { return at(path, base, 4); }
    let t = rule_val::obj_get_str(p, id, "type");
    if kind(p, v) == 0 && rule_val::obj_get_bool(p, id, "nullable", false) { return 0; }
    if !matches(t, kind(p, v)) { return at(path, base, 5); }
    if t == "object" {
        let req = rule_val::obj_get(p, id, "required");
        for i in rule_val::arr_len(p, req) {
            let key = rule_val::as_str(p, rule_val::arr_get(p, req, i));
            if !rule_val::obj_has(p, v, key) { return at(path, child(base, key), 6); }
        }
        let props = rule_val::obj_get(p, id, "properties"); let extra = rule_val::obj_get(p, id, "additionalProperties");
        var j = p.vals[v].first;
        while j >= 0 {
            let e = p.entries[j]; j = e.next; let key = rule_val::sget(p, e.key); var sub = rule_val::obj_get(p, props, key);
            if sub < 0 {
                if extra < 0 { continue; }
                if kind(p, extra) == 1 { if p.vals[extra].bval { continue; } return at(path, child(base, key), 7); }
                sub = extra;
            }
            let rc = run_rule(p, sub, e.val, child(base, key), path); if rc != 0 { return rc; }
        }
    }
    if t == "array" {
        if !in_range(p, id, p.vals[v].count, "minItems", "maxItems") { return at(path, base, 8); }
        let sub = rule_val::obj_get(p, id, "items");
        if sub >= 0 { var j = p.vals[v].first; var i = 0; while j >= 0 {
            let rc = run_rule(p, sub, p.entries[j].val, index_path(base, i), path); if rc != 0 { return rc; }
            i += 1; j = p.entries[j].next;
        } }
    }
    if t == "string" {
        let text = rule_val::as_str(p, v); var n = 0;
        for c in text { if (c & 192) != 128 { n += 1; } }
        if !in_range(p, id, n, "minLength", "maxLength") { return at(path, base, 8); }
        let choices = rule_val::obj_get(p, id, "enum");
        if choices >= 0 {
            for i in rule_val::arr_len(p, choices) { if rule_val::as_str(p, rule_val::arr_get(p, choices, i)) == text { return 0; } }
            return at(path, base, 8);
        }
    }
    if t == "integer" && !in_range(p, id, p.vals[v].ival, "minimum", "maximum") { return at(path, base, 8); }
    return 0;
}
fn validate(plan: const u8[:], data: const u8[:], path: u8[>..]&) -> i64 {
    var normalized = str(""); let rc = emit_validator(plan, normalized, path); if rc != 0 { return rc; }
    var p = rule_val::Pool { .. }; let schema = decode(p, normalized); let value = decode(p, data);
    if schema < 0 || value < 0 { return at(path, "#", 1); }
    return run_rule(p, schema, value, "#", path);
}
fn validate_compiled(plan: const u8[:], data: const u8[:], path: u8[>..]&) -> i64 {
    path.clear();
    var p = rule_val::Pool { .. }; let schema = decode(p, plan); let value = decode(p, data);
    if schema < 0 || value < 0 { return at(path, "#", 1); }
    return run_rule(p, schema, value, "#", path);
}
fn is_valid(schema: const u8[:], data: const u8[:]) -> bool {
    var path = str("");
    return validate(schema, data, path) == 0;
}
fn is_valid_schema(schema: const u8[:]) -> bool {
    var out = str(""); var path = str("");
    return emit_validator(schema, out, path) == 0;
}
