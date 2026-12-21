# API Reference (`schema_validate`)

Namespace: `schema_validate`

## Functions

- `validate_diagnostic(code: i64) -> const u8[:]` — Maps a numeric validation error code to its diagnostic message.
- `emit_validator(schema: const u8[:], out: u8[>..]&, path: u8[>..]&) -> i64` — Resolves local `$ref` pointers and emits a normalized validator plan JSON into `out` (`0` on success).
- `validate(plan: const u8[:], data: const u8[:], path: u8[>..]&) -> i64` — Normalizes `plan` and validates `data`, writing the failing JSON pointer to `path` (`0` on success).
- `validate_compiled(plan: const u8[:], data: const u8[:], path: u8[>..]&) -> i64` — Validates `data` directly against an already-emitted `plan` without re-normalizing (`0` on success).
- `is_valid(schema: const u8[:], data: const u8[:]) -> bool` — Convenience boolean check returning `true` when `data` satisfies `schema`.
- `is_valid_schema(schema: const u8[:]) -> bool` — Returns `true` if `schema` is a valid schema definition.
