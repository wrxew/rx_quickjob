-- client/cardock.lua

local ESX = exports['es_extended']:getSharedObject()

local DockVehicle = nil
local LastCleanup = 0

-- =========================
-- CONFIG
-- =========================

local SpawnCoords = vec4(
    1209.2842,
    -3262.3767,
    4.9007,
    266.4407
)

local StoreCoords = vec4(
    1215.5884,
    -3259.1499,
    5.5155,
    99.2561
)

local AllowedZones = {

    vec4(1298.5955, -3349.3867, 6.3310, 211.8202),
    vec4(679.3497, -3351.9697, 47.0526, 312.6884),
    vec4(675.7372, -2898.8618, 6.2174, 276.9344),
    vec4(1223.5139, -2900.1719, 5.8616, 354.2067)
}

local ZoneRadius = 450.0
local CleanupTimer = 1000 * 60 * 10 -- 10 min

-- =========================
-- UTILS
-- =========================

local function Notify(msg)
    ESX.ShowNotification(msg)
end

local function LoadModel(model)

    local hash = joaat(model)

    RequestModel(hash)

    while not HasModelLoaded(hash) do
        Wait(0)
    end

    return hash
end

local function IsInsideAllowedZone(coords)

    for _, zone in pairs(AllowedZones) do

        local dist = #(coords - vec3(
            zone.x,
            zone.y,
            zone.z
        ))

        if dist <= ZoneRadius then
            return true
        end
    end

    return false
end

-- =========================
-- SPAWN VEHICLE
-- =========================

local function SpawnDockVehicle()

    if DockVehicle
    and DoesEntityExist(DockVehicle) then

        Notify('Ya existe un vehiculo activo.')
        return
    end

    local model = LoadModel('caddy3')

    DockVehicle = CreateVehicle(
        model,
        SpawnCoords.x,
        SpawnCoords.y,
        SpawnCoords.z,
        SpawnCoords.w,
        true,
        false
    )

    SetVehicleNumberPlateText(
        DockVehicle,
        'QUACK'
    )

    SetVehicleDirtLevel(
        DockVehicle,
        0.0
    )

    SetEntityAsMissionEntity(
        DockVehicle,
        true,
        true
    )

    Notify('Vehiculo portuario generado.')
end

-- =========================
-- STORE VEHICLE
-- =========================

local function StoreDockVehicle()

    if DockVehicle
    and DoesEntityExist(DockVehicle) then

        DeleteEntity(DockVehicle)

        DockVehicle = nil

        Notify('Vehiculo guardado.')
    end
end

-- =========================
-- SPAWN MARKER
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        local ped = PlayerPedId()

        local coords = GetEntityCoords(ped)

        local dist = #(coords - vec3(
            SpawnCoords.x,
            SpawnCoords.y,
            SpawnCoords.z
        ))

        if dist <= 20.0 then

            sleep = 0

            DrawMarker(
                36,
                SpawnCoords.x,
                SpawnCoords.y,
                SpawnCoords.z + 0.2,
                0.0,0.0,0.0,
                0.0,0.0,0.0,
                1.2,
                1.2,
                1.2,
                255,
                255,
                0,
                180,
                false,
                true,
                2,
                false,
                nil,
                nil,
                false
            )

            if dist <= 2.5 then

                ESX.ShowHelpNotification(
                    'Presiona ~INPUT_CONTEXT~ para sacar Caddy'
                )

                if IsControlJustReleased(0, 38) then
                    SpawnDockVehicle()
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- STORE MARKER
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        local ped = PlayerPedId()

        local coords = GetEntityCoords(ped)

        local dist = #(coords - vec3(
            StoreCoords.x,
            StoreCoords.y,
            StoreCoords.z
        ))

        if dist <= 20.0 then

            sleep = 0

            DrawMarker(
                25,
                StoreCoords.x,
                StoreCoords.y,
                StoreCoords.z - 0.95,
                0.0,0.0,0.0,
                0.0,0.0,0.0,
                1.5,
                1.5,
                1.0,
                0,
                255,
                0,
                180,
                false,
                true,
                2,
                false,
                nil,
                nil,
                false
            )

            if dist <= 3.0 then

                if IsPedInVehicle(
                    ped,
                    DockVehicle,
                    false
                ) then

                    ESX.ShowHelpNotification(
                        'Presiona ~INPUT_CONTEXT~ para guardar Caddy'
                    )

                    if IsControlJustReleased(0, 38) then
                        StoreDockVehicle()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- AREA LIMIT
-- =========================

CreateThread(function()

    while true do

        Wait(2000)

        if DockVehicle
        and DoesEntityExist(DockVehicle) then

            local coords = GetEntityCoords(
                DockVehicle
            )

            if not IsInsideAllowedZone(coords) then

                TaskLeaveVehicle(
                    PlayerPedId(),
                    DockVehicle,
                    0
                )

                SetVehicleEngineOn(
                    DockVehicle,
                    false,
                    true,
                    true
                )

                Notify(
                    'No puedes salir del area portuaria.'
                )

                SetEntityCoords(
                    DockVehicle,
                    SpawnCoords.x,
                    SpawnCoords.y,
                    SpawnCoords.z
                )

                SetEntityHeading(
                    DockVehicle,
                    SpawnCoords.w
                )
            end
        end
    end
end)

-- =========================
-- AUTO CLEANUP
-- =========================

CreateThread(function()

    while true do

        Wait(60000)

        local timer = GetGameTimer()

        if (timer - LastCleanup)
        >= CleanupTimer then

            LastCleanup = timer

            if DockVehicle
            and DoesEntityExist(DockVehicle) then

                DeleteEntity(DockVehicle)

                DockVehicle = nil
            end
        end
    end
end)