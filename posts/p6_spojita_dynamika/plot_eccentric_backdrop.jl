using Plots, LaTeXStrings

"""
    plot_eccentric_backdrop(; r=3.0, q=1.5, ω=1.0, φ0=0.0, t_max=4π, t_now=1.1, dt=0.05)

Vykreslí:
- levý panel: kruhovou kulisu (poloměr r) se středem ve vzdálenosti q od osy otáčení [0, 0],
  popis rozměrů a vyznačený nejvyšší bod kulisy v čase `t_now`.
- pravý panel: časový průběh maximální výšky y_max(t) = r + q * sin(ω*t + φ0).
"""
function plot_eccentric_backdrop(;
    r::Float64=3.0,
    q::Float64=1.5,
    ω::Float64=1.0,
    φ0::Float64=0.0,
    t_max::Float64=4π,
    dt::Float64=0.05
)
    # Časová osa a průběh maximální výšky
    ts = collect(0.0:dt:t_max)
    ymax_ts = r .+ q .* sin.(ω .* ts .+ φ0)

    # --- LEVÝ PANEL: Geometrie a rozměry kulisy ---
    bound = max(r + q, 2.0) * 1.25
    p_top = plot(
        # x_circ, y_circ,
        aspect_ratio=:equal,
        xlim=(-bound, bound),
        ylim=(-bound, bound),
        lw=2.5,
        color=:royalblue,
        # label="",
        xlabel="Osa x ",
        ylabel="Výška z",
        title="Kulisa a excentrická osa ",
        legend=:outerright,
        grid=true
    )

    # --- PRAVÝ PANEL: Časový průběh maximální výšky ---
    p_bottom = plot(
        ts, ymax_ts,
        ylim=(0, bound),
        lw=2.5,
        color=:purple,
        label="z_max(t) = r + q·sin(ωt + φ₀)",
        xlabel="Čas t",
        ylabel="Maximální výška z_max ",
        title="Časový průběh maximální výšky",
        legend=:outerright,
        grid=true
    )
    # Mezní úrovně r - q a r + q
    hline!(p_bottom, [r + q], ls=:dash, lw=1.2, color=:gray, label="Max. mez r + q = $(r + q) ")
    hline!(p_bottom, [r - q], ls=:dash, lw=1.2, color=:gray, alpha=0.7, label="Min. mez r - q = $(r - q) ")


    function eccentric_backdrop(t_now, tcolor; dimensions=0)
        # Aktuální poloha středu kruhu a nejvyššího bodu v čase t_now
        xc_now = q * cos(ω * t_now + φ0)
        yc_now = q * sin(ω * t_now + φ0)
        ymax_now = yc_now + r

        # Kružnice kulisy v čase t_now
        θ = range(0, 2π, length=200)
        x_circ = xc_now .+ r .* cos.(θ)
        y_circ = yc_now .+ r .* sin.(θ)

        # Vodorovná čára úrovně aktuální maximální výšky
        hline!(p_top, [ymax_now], ls=:dot, lw=1.2, color=tcolor, alpha=0.6, label=false)

        # Aktuální bod v čase t_now
        scatter!(p_bottom, [t_now], [ymax_now], color=tcolor, markersize=6, label="Aktuální t = $(round(t_now, digits=2)) s")
        vline!(p_bottom, [t_now], ls=:dot, lw=1.2, color=tcolor, alpha=0.6, label=false)


        plot!(p_top,
            x_circ, y_circ,
            aspect_ratio=:equal,
            xlim=(-bound, bound),
            ylim=(-bound, bound),
            lw=5,
            color=tcolor,
            label="Kulisa (t = $(round(t_now, digits=2)))",
            legend=:outerright,
            grid=true
        )
        scatter!(p_top, [xc_now], [ymax_now], color=tcolor, markersize=6,
            label="z_max (t = $(round(t_now, digits=2)))"
        )
        if dimensions != 0

            x_ecirc = q .* cos.(θ)
            y_ecirc = q .* sin.(θ)

            plot!(p_top,
                x_ecirc, y_ecirc,
                aspect_ratio=:equal,
                xlim=(-bound, bound),
                ylim=(-bound, bound),
                lw=1,
                color=:gray,
                label="Dráha středu kruhu",
                legend=:outerright,
                grid=true
            )

            # Osa otáčení v počátku [0, 0]
            scatter!(p_top, [0.0], [0.0], color=:black, markersize=15, marker=:diamond, label="Osa otáčení [0, 0]")
            # Popisy rozměrů v grafu
            annotate!(p_top, xc_now / 2-0.3, yc_now / 2 - 0.8 * bound / 4, text("q = $(q)", :black, 9))
            annotate!(p_top, xc_now + r / 2 + 0.5, yc_now - 0.52, text("r = $(r)", :purple, 9))
        end

        plot!(p_top, [0.0, xc_now], [0.0, yc_now], ls=:solid, lw=1, color=:black,
            label=""
        )
        scatter!(p_top, [xc_now], [yc_now], color=tcolor, markersize=8,
            label=""
        )

    end

    eccentric_backdrop(6.0, :green)
    eccentric_backdrop(8.0, :red)
    eccentric_backdrop(0.42, :blue; dimensions=1)


    # Spojení dvou panelů vedle sebe
    return plot(p_top, p_bottom, layout=(2, 1), size=(800, 1020), margin=5Plots.mm)
end

