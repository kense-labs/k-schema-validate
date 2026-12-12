import std;
import schema_validate from "..";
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
    print("E2E OK");
}
