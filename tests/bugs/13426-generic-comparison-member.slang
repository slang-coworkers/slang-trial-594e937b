// A pair of comparisons on a member access, where a `<` is later followed by
// `>` and then `(`, must parse as comparisons rather than as a generic
// application `uv.y<a || uv.y>(a)`. The speculative generic-app parse used to
// fire whenever the checked base of a member access was neither a declaration
// reference nor an overload set; a vector swizzle such as `uv.y` checks to a
// SwizzleExpr, so the reported code failed with E39999
// "expected a generic when using '<...>'". (shader-slang/slang#13426)

//TEST:INTERPRET(filecheck=CHECK):

struct Point
{
    float x;
    float y;
}

struct Box<T>
{
    T v;
}

struct Holder
{
    float eval<T>(float v) { return v * 2.0; }
    static float doubleIt<U>(float v) { return v * 4.0; }
}

float pick<T>(float v) { return v + 1.0; }

void main()
{
    float2 uv = float2(0.25, 0.75);
    float a = 0.5;
    float y = 0.75;
    Point s = {0.25, 0.75};
    float2 arr[2] = {float2(0.25, 0.75), float2(0.5, 0.5)};

    // The reported repro: `<` and `>` around a swizzle member access.
    // CHECK: repro=1
    printf("repro=%d\n", int(uv.y < a || uv.y > (a)));

    // Arithmetic operands on both sides, grouping parens after `>`.
    // CHECK: ranged=1
    printf("ranged=%d\n", int(uv.y < a + 0.25 || uv.y > (1.0 - a)));

    // A chained swizzle as both operands.
    float3 uv3 = float3(0.25, 0.5, 0.75);
    // CHECK: chained=0
    printf("chained=%d\n", int(uv3.xy.y < a || uv3.xy.y > (a)));

    // A swizzle on an indexed element.
    // CHECK: indexed=1
    printf("indexed=%d\n", int(arr[0].y < a || arr[0].y > (a)));

    // The same expression on a plain local variable parsed correctly before
    // the fix and must keep parsing as comparisons.
    // CHECK: plain=1
    printf("plain=%d\n", int(y < a || y > (a)));

    // The same expression on a non-swizzle struct member parsed correctly
    // before the fix and must keep parsing as comparisons.
    // CHECK: field=1
    printf("field=%d\n", int(s.y < a || s.y > (a)));

    // Generic applications that follow a name or a member must keep parsing
    // as generic applications.
    Holder h;
    Box<float> b;
    b.v = 1.0;
    // CHECK: eval=1.000000
    printf("eval=%f\n", h.eval<float>(0.5));
    // CHECK: static-eval=1.000000
    printf("static-eval=%f\n", Holder.doubleIt<float>(0.25));
    // CHECK: pick=2.000000
    printf("pick=%f\n", pick<float>(1.0));
    // CHECK: box=1.000000
    printf("box=%f\n", b.v);
}
