/* A test header for `bnl bind`: the things C headers do. */
#ifndef SHAPES_H
#define SHAPES_H

#include <stdint.h>
#include <stddef.h>

#if defined(_WIN32) && defined(SHAPES_DLL)
#  define SHAPES_API __declspec(dllimport)
#else
#  define SHAPES_API __attribute__((visibility("default")))
#endif

#define SHAPES_VERSION_MAJOR 2
#define SHAPES_VERSION ((SHAPES_VERSION_MAJOR << 16) | 5)
#define SHAPES_NAME "shapes {lib}\n"
#define SHAPES_PI 3.14159
#define SHAPES_SCALE 0.5f
#define SHAPES_MASK (~0u)
#define SHAPES_NEG (-12)
#define SHAPES_BIG 0x100000000LL
#define SHAPES_CAST ((uint8_t)300)
#define SHAPES_FLAGS (SHAPE_FILLED | SHAPE_HIDDEN)
#define SHAPES_SQUARE(x) ((x) * (x))
#define SHAPES_CONCAT(a, b) a##b
#define SHAPES_EMPTY

typedef enum shape_kind {
    SHAPE_CIRCLE,
    SHAPE_RECT = 5,
    SHAPE_POLY,
    SHAPE_LAST = SHAPE_POLY + 10
} shape_kind;

enum { SHAPE_FILLED = 1 << 0, SHAPE_HIDDEN = 1 << 1 };

typedef struct shape_point { double x, y; } shape_point;

typedef struct _shape_rect {
    shape_point min, max;
} shape_rect;

struct shape_poly;                       /* opaque */
typedef struct shape_poly *shape_poly_ref;

typedef int (*shape_visit_fn)(const shape_point *p, void *user);

typedef union shape_value {
    int32_t i;
    int64_t l;
    uint8_t bytes[12];
} shape_value;

typedef union shape_real { float f; double d; } shape_real;   /* floats only: not by value */

struct shape_info {
    shape_kind kind;
    unsigned int flags;
    char name[16];
    const char *label;
    size_t count;
    long tag;
    shape_value value;
    struct { int a, b; } pair;
    shape_visit_fn visit;
    void (*on_free)(void *);
    struct shape_info *next;
};

struct shape_bits { unsigned a : 3; unsigned b : 5; };

#pragma pack(push, 1)
struct shape_packed { char c; int i; };
#pragma pack(pop)

SHAPES_API int shape_version(void);
SHAPES_API const char *shape_name(shape_kind kind);
SHAPES_API shape_poly_ref shape_poly_new(size_t capacity);
SHAPES_API void shape_poly_free(shape_poly_ref poly);
SHAPES_API int shape_poly_add(shape_poly_ref poly, shape_point p);
SHAPES_API shape_rect shape_poly_bounds(shape_poly_ref poly);
SHAPES_API int shape_poly_visit(shape_poly_ref poly, shape_visit_fn visit, void *user);
SHAPES_API double shape_area(const struct shape_info *info, int (*cmp)(const void *, const void *));
SHAPES_API shape_value shape_value_of(int64_t l);
SHAPES_API shape_real shape_real_of(double d);
SHAPES_API int shape_printf(const char *format, ...);
SHAPES_API void shape_bits_set(struct shape_bits bits);
SHAPES_API long double shape_precise(void);
SHAPES_API int match(int type);
SHAPES_API void shape_matrix(double m[4][4], unsigned char flags);
SHAPES_API int SHAPES_CONCAT(shape_, count)(void);
static inline int shape_twice(int x) { return x * 2; }
extern int shape_errors;

#endif
