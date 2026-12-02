function plot_scenarios(
    figname,
    scenarios;
    g=9.81,
    plot_title="Hopsající kulička",
    layout=(5, 1),
    size=(1200, 800)
)

    plots = []

    for sc in scenarios

        ω = hz_to_omega(sc.f)

        events =
            simulate(
                A=sc.A,
                ω=ω,
                φ=sc.φ,
                g=g,
                tmax=sc.tmax
            )

        tt, zz = trajectory(
            events, sc.A, ω, sc.φ, g
        )

        Γ = sc.A * ω^2 / g
        if length(plots)==0
            l=:right #:outerright
        else
            l=false
        end
        p = plot(
            tt, plate_z.(tt, sc.A, ω, sc.φ);
            xlabel="Čas t",
            ylabel="výška z ",
            lw=3.0,
            label="deska",
            legend=l,
            color=:blue,
            titlefontsize=10,
            title=
            "f=$(round(sc.f,digits=0))Hz  A=$(sc.A) ϕ=$(round(sc.φ,digits=2)) Γ=$(round(Γ,digits=2))"
        )

        plot!(
            p, tt, zz;
            lw=1,
            label="kulička",
            color=:red,
        )

        push!(plots, p)
    end

    p_all=plot(
        plots...;
        layout=layout,
        size=size,
        plot_title=plot_title,
        plot_titlefontsize=15
    )
    savefig(p_all, "./figs/" * figname * ".png")
    return
end
