using Roots
using Plots

# ============================================================
# STAVY
# ============================================================

@enum State STICK FLIGHT

# ============================================================
# DESKA
# ============================================================

plate_z(t, A, ω, φ) =
    A*cos(ω*t + φ)

plate_v(t, A, ω, φ) =
    -A*ω*sin(ω*t + φ)

plate_a(t, A, ω, φ) =
    -A*ω^2*cos(ω*t + φ)

# ============================================================
# UDÁLOSTI
# ============================================================

struct Event
    t::Float64
    z::Float64
    v::Float64
    state::State
end

# ============================================================
# ODLEPENÍ
#
# N = m(g + a_d)
#
# N = 0
# =>
# cos(θ) = 1/Γ
#
# fyzikální odlepení:
# sin(θ) < 0
# ============================================================

function lift_off_time(t0, A, ω, φ, g)

    Γ = A*ω^2/g

    Γ <= 1 && return Inf

    α = acos(1/Γ)

    θ0 = ω*t0 + φ

    θlift = 2π - α

    if θlift <= θ0

        k =
            floor(
                Int,
                (θ0-θlift)/(2π)
            ) + 1

        θlift += 2π*k
    end

    return (θlift-φ)/ω
end

# ============================================================
# RELATIVNÍ VZDÁLENOST
# ============================================================

function relative_distance(
    τ,
    t0,
    z0,
    v0,
    A,
    ω,
    φ,
    g
)

    z0 +
        v0*τ -
        0.5*g*τ^2 -
        plate_z(t0+τ, A, ω, φ)

end

# ============================================================
# RELATIVNÍ RYCHLOST
# ============================================================

function relative_velocity(
    τ,
    t0,
    v0,
    A,
    ω,
    φ,
    g
)

    v0 -
        g*τ +
        A*ω*sin(
        ω*(t0+τ)+φ
    )

end

# ============================================================
# PRVNÍ BOD OBRATU
# ============================================================

function first_turning_point(
    t0,
    z0,
    v0,
    A,
    ω,
    φ,
    g
)

    u(τ) = relative_velocity(
        τ, t0, v0, A, ω, φ, g
    )

    τ1 = 1e-12
    u1 = u(τ1)

    while τ1 < 1e4

        τ2 =
            1.05*τ1 + 1e-8

        u2 = u(τ2)

        if u1 > 0 && u2 <= 0

            return find_zero(
                u,
                (τ1, τ2),
                Bisection()
            )

        end

        τ1 = τ2
        u1 = u2
    end

    return nothing
end

# ============================================================
# NÁRAZ / GRAZING
# ============================================================

function impact_time(
    t0,
    z0,
    v0,
    A,
    ω,
    φ,
    g;
    grazing_tol=1e-12
)

    r(τ) = relative_distance(
        τ, t0, z0, v0, A, ω, φ, g
    )

    τturn = first_turning_point(
        t0, z0, v0, A, ω, φ, g
    )

    isnothing(τturn) &&
        return (0.0, :grazing)

    rmax = r(τturn)

    if rmax < grazing_tol
        return (0.0, :grazing)
    end

    τ1 = τturn
    r1 = r(τ1)

    while τ1 < 1e4

        τ2 =
            1.05*τ1 + 1e-8

        r2 = r(τ2)

        if r1 > 0 && r2 <= 0

            τimpact =
                find_zero(
                    r,
                    (τ1, τ2),
                    Bisection()
                )

            return (τimpact, :impact)
        end

        τ1 = τ2
        r1 = r2
    end

    error("Impact not found")
end

# ============================================================
# SIMULACE
# ============================================================

function simulate(;
    A=0.02,
    ω=60.0,
    φ=π/4,
    g=9.81,
    tmax=5.0,
    start_in_contact=true,
    v0=0.0
)

    if start_in_contact
        v = plate_v(0, A, ω, φ)
        state = STICK
    else
        v = v0
        state = FLIGHT
    end

    events = Event[]
    t = 0.0
    z = plate_z(t, A, ω, φ)
    vd0 = plate_v(t, A, ω, φ)
    N0 = g + plate_a(t, A, ω, φ)

    if abs(v0-vd0) < 1e-10 &&
        N0 > 0
        state = STICK
        v = vd0
    else
        state = FLIGHT
        v = v0
    end

    push!(
        events,
        Event(t, z, v, state)
    )

    while t < tmax

        # ----------------------------------------------------
        # STICK
        # ----------------------------------------------------
        if state == STICK
            tlift = lift_off_time(t, A, ω, φ, g)

            tlift > tmax && break

            t = tlift
            z = plate_z(t, A, ω, φ)
            v = plate_v(t, A, ω, φ)
            state = FLIGHT

            push!(
                events,
                Event(t, z, v, state)
            )

            # ----------------------------------------------------
            # FLIGHT
            # ----------------------------------------------------
        else

            τ, status = impact_time(t, z, v, A, ω, φ, g)

            if status == :grazing

                ad = plate_a(t, A, ω, φ)

                if ad > -g
                    state = STICK
                    v = plate_v(t, A, ω, φ)
                    continue
                else
                    τ = 1e-10
                end
            end

            tc = t + τ
            zc = plate_z(tc, A, ω, φ)
            vd = plate_v(tc, A, ω, φ)
            ad = plate_a(tc, A, ω, φ)
            vm = v - g*τ
            uminus = vm - vd

            if abs(uminus) < 1e-8
                if ad > -g
                    t = tc
                    z = zc
                    v = vd
                    state = STICK
                    push!(
                        events,
                        Event(t, z, v, state)
                    )
                    continue
                end
            end

            vp = 2vd - vm
            t = tc
            z = zc
            v = vp

            push!(
                events,
                Event(t, z, v, FLIGHT)
            )
        end
    end

    return events
end

# ============================================================
# REKONSTRUKCE TRAJEKTORIE
# ============================================================

function trajectory(
    events,
    A,
    ω,
    φ,
    g;
    nsub=100,
    clamp_to_plate=true
)

    tt = Float64[]
    zz = Float64[]

    for i in 1:(length(events)-1)

        e1 = events[i]
        e2 = events[i+1]

        ts =
            range(
                e1.t,
                e2.t;
                length=nsub
            )

        # --------------------------------------------------
        # interval STICK
        # --------------------------------------------------

        if e1.state == STICK &&
            e2.state == FLIGHT

            zs =
                plate_z.(
                    ts,
                    A,
                    ω,
                    φ
                )

            # --------------------------------------------------
            # interval FLIGHT
            # --------------------------------------------------

        else

            zs = similar(ts)

            for (k, t) in pairs(ts)

                s = t - e1.t

                z =
                    e1.z +
                        e1.v*s -
                        0.5*g*s^2

                if clamp_to_plate

                    zp =
                        plate_z(
                            t,
                            A,
                            ω,
                            φ
                        )

                    z = max(z, zp)
                end

                zs[k] = z
            end
        end

        append!(tt, ts)
        append!(zz, zs)

    end

    return tt, zz
end

"""
Převede frekvenci v otáčkách za sekundu (Hz)
na úhlovou frekvenci ω [rad/s].
"""
hz_to_omega(f) = 2π * f

