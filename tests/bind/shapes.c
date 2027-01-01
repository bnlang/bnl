/* The C side of tests/bind/shapes: implements shapes.h (freestanding: no C library). */
#include "shapes.h"

int shape_errors = 0;

int shape_version(void) { return SHAPES_VERSION; }

const char *shape_name(shape_kind kind) {
    return kind == SHAPE_CIRCLE ? "circle" : kind == SHAPE_RECT ? "rect" : "poly";
}

struct shape_poly { shape_point points[8]; size_t count; };
static struct shape_poly pool[2];
static int used = 0;

shape_poly_ref shape_poly_new(size_t capacity) {
    (void)capacity;
    struct shape_poly *p = &pool[used++ % 2];
    p->count = 0;
    return p;
}
void shape_poly_free(shape_poly_ref poly) { poly->count = 0; }
int shape_poly_add(shape_poly_ref poly, shape_point p) {
    if (poly->count >= 8) return -1;
    poly->points[poly->count++] = p;
    return (int)poly->count;
}
shape_rect shape_poly_bounds(shape_poly_ref poly) {
    shape_rect r = { poly->points[0], poly->points[0] };
    for (size_t i = 1; i < poly->count; i++) {
        shape_point p = poly->points[i];
        if (p.x < r.min.x) r.min.x = p.x;
        if (p.y < r.min.y) r.min.y = p.y;
        if (p.x > r.max.x) r.max.x = p.x;
        if (p.y > r.max.y) r.max.y = p.y;
    }
    return r;
}
int shape_poly_visit(shape_poly_ref poly, shape_visit_fn visit, void *user) {
    int n = 0;
    for (size_t i = 0; i < poly->count; i++) n += visit(&poly->points[i], user);
    return n;
}
double shape_area(const struct shape_info *info, int (*cmp)(const void *, const void *)) {
    /* uses every member, so a layout difference shows */
    double a = (double)info->kind + info->flags * 10.0 + info->name[1] + info->count * 100.0 + (double)info->tag;
    a += info->value.l * 0.25 + info->pair.a * 1000.0 + info->pair.b * 10000.0;
    a += info->visit ? 100000.0 : 0.0;
    a += info->next == 0 ? 1000000.0 : 0.0;
    a += info->label[0] == 'L' ? 0.5 : 0.0;
    a += cmp(&info->flags, &info->kind);
    if (info->on_free) info->on_free((void *)info->label);
    return a;
}
void shape_matrix(double m[4][4], unsigned char flags) {
    for (int i = 0; i < 4; i++)
        for (int j = 0; j < 4; j++) m[i][j] = (i == j) ? flags : 0;
}
int shape_count(void) { return used; }
shape_value shape_value_of(int64_t l) { shape_value v; v.l = l; return v; }
shape_real shape_real_of(double d) { shape_real r; r.d = d; return r; }

/* the sizes and member places C has, for the Bnlang side to compare */
#define OFFSET(t, m) ((size_t)&((t *)0)->m)
size_t shape_layout(int which) {
    switch (which) {
    case 0: return sizeof(struct shape_info);
    case 1: return OFFSET(struct shape_info, value);
    case 2: return OFFSET(struct shape_info, pair);
    case 3: return OFFSET(struct shape_info, next);
    case 4: return sizeof(shape_value);
    case 5: return sizeof(shape_rect);
    default: return 0;
    }
}
