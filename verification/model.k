import std;
import schema_validate from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let samples = ["{}", "{\"v\":null}", "{\"v\":false}", "{\"v\":0}", "{\"v\":1}", "{\"v\":2}", "{\"v\":3}", "{\"v\":4}", "{\"v\":\"1\"}"];
    var k = 0;
    for lo in 3 { for delta in 3 { for required in 2 { for nullable in 2 { for reference in 2 {
        let hi = lo + delta;
        let field = str("{\"type\":\"integer\",\"minimum\":", lo, ",\"maximum\":", hi, ",\"nullable\":", if nullable == 1 { "true" } else { "false" }, "}");
        let definition = str("{\"type\":\"object\",\"properties\":{\"v\":", if reference == 1 { "{\"$ref\":\"#/definitions/X\"}" } else { field[..] }, "},\"definitions\":{\"X\":", field, "},\"required\":", if required == 1 { "[\"v\"]" } else { "[]" }, "}");
        var out = str(""); var path = str(""); var repeated = str("");
        let status = schema_validate::emit_validator(definition, out, path);
        let same = schema_validate::emit_validator(definition, repeated, path) == 0 && out[..] == repeated[..] && find(out, "$ref") < 0;
        for i in samples.len {
            let rc = schema_validate::validate(out, samples[i], path);
            let expected = if i == 0 { if required == 0 { 0 } else { 6 } } else if i == 1 && nullable == 1 { 0 } else if i < 3 || i == 8 { 5 } else if i < 3 + lo || i > 3 + hi { 8 } else { 0 };
            law(k, expected == 0, rc == 0, rc == expected && same && status == 0 && path[..] == (if expected == 0 { "" } else { "#/v" })); k += 1;
        }
    } } } } }
    var p2 = str("");
    let simple = "{\"type\":\"object\",\"properties\":{\"a\":{\"type\":\"integer\",\"minimum\":1}}}";
    law(k, true, schema_validate::is_valid_schema(simple), !schema_validate::is_valid_schema("{\"type\":\"bogus\"}")); k += 1;
    law(k, true, schema_validate::validate_compiled(simple, "{\"a\":2}", p2) == 0, schema_validate::is_valid(simple, "{\"a\":1}") && !schema_validate::is_valid(simple, "{\"a\":0}"));
}
