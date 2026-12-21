import std;
import schema_validate from "..";
import schema_validate.internal.rule_val;
import os;
fn main() {
    let schema = """
    {"type":"object","required":["spec"],"additionalProperties":false,
    "properties":{"spec":{"$ref":"#/$defs/Spec"}},"$defs":{
      "Spec":{"type":"array","minItems":1,"items":{"$ref":"#/$defs/Item"}},
      "Item":{"type":"object","properties":{"x/y~":{"type":"string","minLength":2,"nullable":true},"mode":{"type":"string","enum":["on","off"]}}}}}
    """;
    var out = str(""); var path = str(""); var next = str("");
    assert(schema_validate::emit_validator(schema, out, path) == 0 && find(out, "$ref") < 0);
    let file = str("rules-", random_seed()); assert(write_file_atomic(file, out) && read_file(file, next) && delete_file(file));
    assert(out[..] == next[..] && schema_validate::validate(next, "{\"spec\":[{}, {\"x/y~\":\"你好\"}, {\"x/y~\":null}]}", path) == 0);
    assert(schema_validate::validate(next, "{\"spec\":[{\"x/y~\":\"你\"}]}", path) == 8 && path[..] == "#/spec/0/x~1y~0");
    assert(schema_validate::validate(next, "{\"spec\":[{\"mode\":\"bad\"}]}", path) == 8 && path[..] == "#/spec/0/mode");
    assert(schema_validate::validate(next, "{\"spec\":[]}", path) == 8 && path[..] == "#/spec");
    assert(schema_validate::validate(next, "{\"spec\":[{}],\"other\":1}", path) == 7 && path[..] == "#/other");
    assert(schema_validate::validate(next, "{}", path) == 6 && path[..] == "#/spec");
    assert(schema_validate::emit_validator("{\"type\":\"object\",\"properties\":{\"spec\":{\"$ref\":\"#/$defs/X\"}}}", out, path) == 3 && path[..] == "#/properties/spec/$ref" && out[..] == next[..]);
    assert(schema_validate::emit_validator("{\"$defs\":{\"A\":{\"$ref\":\"#/$defs/A\"}},\"$ref\":\"#/$defs/A\"}", out, path) == 3 && path[..] == "#/$defs/A");
    assert(schema_validate::emit_validator("{\"type\":\"string\",\"pattern\":\"x\"}", out, path) == 2 && path[..] == "#/pattern" && out[..] == next[..]);
    assert(schema_validate::emit_validator(schema, out, path) == 0 && out[..] == next[..] && path.len == 0);
    assert(schema_validate::validate_diagnostic(6) == "required field missing"); assert(schema_validate::validate(out, "{\"spec\":[{\"x/y~\":\"\xff\"}]}", path) == 1);
    assert(schema_validate::validate(out, "{\"spec\":[{\"x/y~\":\"\\uD800\"}]}", path) == 1);
    exercise_val_branches();
    assert(schema_validate::emit_validator("{\"type\":\"boolean\",\"minimum\":1}", out, path) == 2);
    var add_out = str("");
    assert(schema_validate::emit_validator("{\"type\":\"object\",\"additionalProperties\":{\"type\":\"string\"}}", add_out, path) == 0);
    assert(schema_validate::validate(add_out, "{\"k\":\"😀\"}", path) == 0);
    assert(schema_validate::validate_compiled(add_out, "{\"k\":\"ok\"}", path) == 0);
    assert(schema_validate::is_valid(add_out, "{\"k\":\"ok\"}"));
    assert(!schema_validate::is_valid(add_out, "{\"k\":1}"));
    assert(schema_validate::is_valid_schema(schema));
    assert(!schema_validate::is_valid_schema("{\"type\":\"unknown\"}"));
    print("E2E OK");
}
fn exercise_val_branches() {
    var vp = rule_val::Pool { .. };
    let rich = "{\"a\":null,\"b\":true,\"c\":false,\"d\":-7,\"e\":1.5,\"f\":1.0,\"g\":[],\"h\":[1,2],\"i\":{},\"s\":\"\\\"\\\\\\/\\b\\f\\n\\r\\t\\u0041\\u00e9\\u4e2d\\uD83D\\uDE00\"}";
    let rid, rerr = rule_val::parse_json(vp, rich);
    assert(rid >= 0 && rerr.len == 0);
    let bads = ["", "\"", "\"\\", "\"\\x\"", "\"\\u12\"", "\"\\uGGGG\"", "\"\x01\"", "{1}", "{\"a\"1}", "{\"a\":1", "{\"a\":1 2}", "{\"a\":@}", "[1", "[1 2]", "[@]", "-", "@", "1 2"];
    for b in bads { let bid, berr = rule_val::parse_json(vp, b); assert(bid < 0 && berr.len > 0); }
    let dup_id, dup_err = rule_val::parse_json(vp, "{\"a\":1,\"a\":2}"); assert(dup_id < 0 && dup_err.len > 0);
    let ksp = rule_val::intern(vp, "a"); rule_val::obj_set_span(vp, rid, ksp, rule_val::new_int(vp, 9));
    let empty_sp = rule_val::intern(vp, ""); assert(empty_sp.len == 0);
    assert(rule_val::as_str(vp, rid).len == 0 && rule_val::as_str(vp, -1).len == 0);
    let harr = rule_val::obj_get(vp, rid, "h");
    assert(rule_val::arr_get(vp, harr, 1) >= 0 && rule_val::arr_get(vp, harr, 99) == -1 && rule_val::arr_get(vp, -1, 0) == -1);
    assert(rule_val::obj_get(vp, -1, "a") == -1);
    let bid, berr2 = rule_val::parse_json(vp, "{\"t\":\"True\",\"f\":\"FALSE\",\"i\":1,\"n\":null}"); assert(bid >= 0 && berr2.len == 0);
    assert(rule_val::obj_get_bool(vp, bid, "t", false) && !rule_val::obj_get_bool(vp, bid, "f", true) && rule_val::obj_get_bool(vp, bid, "i", false) && !rule_val::obj_get_bool(vp, bid, "n", false));
    var jout = str("");
    rule_val::to_json(vp, rid, jout, 0, false); assert(jout.len > 10);
    jout.clear(); rule_val::to_json(vp, rid, jout, 2, true); assert(jout.len > 10);
    jout.clear(); rule_val::to_json(vp, rid, jout, 2, false); assert(jout.len > 10);
    jout.clear(); rule_val::to_json(vp, -1, jout, 0, false); assert(jout[..] == "null");
}
