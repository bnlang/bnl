// The C side of structs.bnl: C functions taking and returning structs by value, calling
// Bnlang back through function pointers, and calling Bnlang's `@export` functions.
// Freestanding (no headers): built by tools/test.bnl with clang for each target.

typedef long long i64;
typedef struct { int a, b; } Small;                 // 8 bytes, integers
typedef struct { i64 a, b; } Pair;                  // 16 bytes
typedef struct { int a; float b; double c; } Mixed; // 16 bytes: integer + float parts
typedef struct { float x, y; } V2;                  // 2 floats
typedef struct { float x, y, z; } V3;               // 12 bytes of floats
typedef struct { double x, y, z, w; } V4d;          // 32 bytes of doubles
typedef struct { int v[10]; } Big;                  // 40 bytes
typedef struct { unsigned char a, b, c; } Tiny;     // 3 bytes
typedef struct { Small inner; unsigned char tag; } Nested;

Small make_small(int s) { Small r = { s, s * 2 }; return r; }
i64 sum_small(Small v) { return v.a * 10 + v.b; }
Pair make_pair(int s) { Pair r = { (i64)s << 33, -s }; return r; }
i64 sum_pair(Pair v) { return (v.a >> 33) * 1000 + v.b; }
Mixed make_mixed(int s) { Mixed r = { s, s + 0.5f, s * 0.25 }; return r; }
double sum_mixed(Mixed v) { return v.a * 100 + v.b * 10 + v.c; }
V2 make_v2(float s) { V2 r = { s, s * 2 }; return r; }
float sum_v2(V2 v) { return v.x * 10 + v.y; }
V3 make_v3(float s) { V3 r = { s, s + 1, s + 2 }; return r; }
float sum_v3(V3 v) { return v.x * 100 + v.y * 10 + v.z; }
V4d make_v4d(double s) { V4d r = { s, s * 2, s * 3, s * 4 }; return r; }
double sum_v4d(V4d v) { return v.x + v.y * 10 + v.z * 100 + v.w * 1000; }
Big make_big(int s) { Big r; for (int i = 0; i < 10; i++) r.v[i] = s + i; return r; }
i64 sum_big(Big v) { i64 t = 0; for (int i = 0; i < 10; i++) t = t * 3 + v.v[i]; return t; }
Tiny make_tiny(int s) { Tiny r = { s, s + 1, s + 2 }; return r; }
int sum_tiny(Tiny v) { return v.a * 10000 + v.b * 100 + v.c; }
Nested make_nested(int s) { Nested r = { { s, -s }, 7 }; return r; }
int sum_nested(Nested v) { return v.inner.a * 100 + v.inner.b * 10 + v.tag; }

// Out of registers: on x86_64 Linux/macOS the fourth Pair goes on the stack.
i64 spill(Pair a, Pair b, Pair c, Pair d, int e) {
    return sum_pair(a) + sum_pair(b) * 2 + sum_pair(c) * 3 + sum_pair(d) * 4 + e;
}
int widen(signed char a, unsigned short b, _Bool c) { return a * 100000 + b + (c ? 7 : 0); }
signed char narrow(int x) { return (signed char)x; }

// C calls Bnlang back.
i64 apply_small(i64 (*f)(Small, int), Small v, int k) { return f(v, k) + 1; }
Mixed apply_mixed(Mixed (*f)(Mixed), Mixed v) { Mixed r = f(v); r.a += 1; return r; }
Big apply_big(Big (*f)(Big, V3), Big v, V3 w) { return f(v, w); }

// C calls Bnlang's @export functions.
i64 bnl_scale(Pair p, int k);
V2 bnl_swap(V2 v);
int call_exports(void) {
    Pair p = { 5, 6 };
    V2 v = { 1.5f, 2.5f };
    V2 s = bnl_swap(v);
    return (int)bnl_scale(p, 3) * 100 + (int)(s.x * 10) + (int)s.y;
}
