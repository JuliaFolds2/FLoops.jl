module TestAstTools

import FLoops
using FLoops: unbound_rhs, is_dotcall
using Test

function test_unbound_rhs()
    @test unbound_rhs(:a) == [:a]
    @test unbound_rhs(:(
        let x = 1
            (x, y)
        end
    )) == [:y]
    @test unbound_rhs(quote end) == []
    @test unbound_rhs(quote
        ()
    end) == []
    @test unbound_rhs(quote
        []
    end) == []
    @test unbound_rhs(nothing) == []
end

function test_unbound_rhs_with_module()
    ex = Expr(:var"hygienic-scope", :(f(x)), @__MODULE__)
    @test :x in unbound_rhs(ex)
    @test ex.args[1] == :(f(x))
end

function test_copy_loop_body()
    init = FLoops.initspec(:(buf = zeros(1)))
    reduction = FLoops.ReduceOpSpec(Any[:(s += x)])
    scoped = Expr(:var"hygienic-scope", :(f(x)), @__MODULE__)
    body = Expr(:block, scoped, FLoops.spec_marker(init), FLoops.spec_marker(reduction))
    copied = FLoops.copy_loop_body(body)
    @test copied.args[1].args[1] !== scoped.args[1]
    @test copied.args[1].args[2] === @__MODULE__
    for (marker, spec) in zip(copied.args[2:end], (init, reduction))
        push!(marker.args[2].visible, :x)
        @test isempty(spec.visible)
    end
end

function test_reduce_arg_line_numbers()
    arg = Expr(:block, LineNumberNode(1), :(s = 0), LineNumberNode(2), :x)
    @test FLoops.analyze_rf_args(Expr(:tuple, arg)) == ([:s], [0], [:x])
end

function test_invalid_reduce_args()
    for arg in (:s, :(s; x; y))
        @test_throws ArgumentError FLoops.analyze_rf_args(Expr(:tuple, arg))
    end
end

function test_is_dotcall()
    @test is_dotcall(:(a .+ b))
    @test is_dotcall(:(.√a))
    @test is_dotcall(:(f.(x)))
    @test is_dotcall(:((f.a).(b)))
    @test !is_dotcall(:(a + b))
    @test !is_dotcall(:(√a))
    @test !is_dotcall(:(f(x)))
    @test !is_dotcall(:(f.a))
    @test !is_dotcall(:((f.a)(b)))
    @test !is_dotcall(:(f.a(b)))
end

function test_is_dotcall_nargs()
    @test is_dotcall(:(a .+ b), 2)
    @test is_dotcall(:(.√a), 1)
    @test is_dotcall(:(f.(x)), 1)
    @test is_dotcall(:((f.a).(b)), 1)
    @test !is_dotcall(:(a .+ b), 1)
    @test !is_dotcall(:(.√a), 2)
    @test !is_dotcall(:(f.(x)), 2)
    @test !is_dotcall(:((f.a).(b)), 2)
    @test !is_dotcall(:(a + b), 2)
    @test !is_dotcall(:(√a), 1)
    @test !is_dotcall(:(f(x)), 1)
    @test !is_dotcall(:(f.a), 1)
    @test !is_dotcall(:((f.a)(b)), 1)
    @test !is_dotcall(:(f.a(b)), 1)
end

end  # module
