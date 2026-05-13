-- rx_quackjob/cl_job.lua

local ESX = exports['es_extended']:getSharedObject()

local CurrentJob = nil

local JobVehicle = nil
local JobTrailer = nil

local DeliveryBlip = nil
local ReturnBlip = nil
local MainBlip = nil

local RadioMessagePlayed = false
local WarningCooldown = 0
local DeliveryStarted = false
local CargoHealth = 100.0
local AccidentTriggered = false

local VehicleBlip = nil

-- =========================
-- UTILS
-- =========================

function Notify(msg)
    ESX.ShowNotification(msg)
end

function LoadModel(model)

    local hash = joaat(model)

    RequestModel(hash)

    while not HasModelLoaded(hash) do
        Wait(0)
    end

    return hash
end

function CreateMissionBlip(coords, sprite, color, text)

    local blip = AddBlipForCoord(
        coords.x,
        coords.y,
        coords.z
    )

    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, color)
    SetBlipScale(blip, 0.9)
    SetBlipRoute(blip, true)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(text)
    EndTextCommandSetBlipName(blip)

    return blip
end

local function HasLicense()

    return exports.ox_inventory:Search(
        'count',
        Config_job.LicenseItem
    ) > 0
end

local function HasCorrectJob()

    local playerData = ESX.GetPlayerData()

    return playerData.job
    and playerData.job.name
    == Config_job.JobName
end

local function Cleanup()

    if DeliveryBlip then
        RemoveBlip(DeliveryBlip)
        DeliveryBlip = nil
    end

    if ReturnBlip then
        RemoveBlip(ReturnBlip)
        ReturnBlip = nil
    end

    if JobVehicle
    and DoesEntityExist(JobVehicle) then

        DeleteEntity(JobVehicle)
        JobVehicle = nil
    end

    if JobTrailer
    and DoesEntityExist(JobTrailer) then

        DeleteEntity(JobTrailer)
        JobTrailer = nil
    end

    RadioMessagePlayed = false
    WarningCooldown = 0
    DeliveryStarted = false
    CargoHealth = 100.0
    AccidentTriggered = false
        CurrentJob = nil
    end

    if VehicleBlip then
        RemoveBlip(VehicleBlip)
        VehicleBlip = nil
    end

-- =========================
-- RESUMEN DE PAGO
-- =========================

function ShowPaymentSummary(data)

    local lines = {

        '~b~===== RESUMEN DE ENTREGA =====~s~',

        ('Pago Base: ~g~$%s~s~')
        :format(data.base)
    }

    if data.damagePenalty > 0 then

        lines[#lines + 1] = (

            'Daños de Carga: ~r~-%s%%~s~'
        ):format(data.damagePenalty)
    end

    if data.timeBonus > 0 then

        lines[#lines + 1] = (

            'Bonus por Rapidez: ~g~+%s%%~s~'
        ):format(data.timeBonus)
    end

    if data.timePenalty > 0 then

        lines[#lines + 1] = (

            'Penalizacion por Tardanza: ~r~-%s%%~s~'
        ):format(data.timePenalty)
    end

    lines[#lines + 1] = (

        'Integridad de Carga: ~y~%s%%~s~'
    ):format(math.floor(CargoHealth))

    lines[#lines + 1] = (

        'Pago Final: ~g~$%s~s~'
    ):format(data.final)

    local finalText =
        table.concat(lines, '\n')

    BeginTextCommandPrint('STRING')

    AddTextComponentSubstringPlayerName(
        finalText
    )

    EndTextCommandPrint(12000, true)
end

-- =========================
-- UTILS EXTRA
-- =========================

function GetDeliveryLocation(coords)

    local streetHash = GetStreetNameAtCoord(
        coords.x,
        coords.y,
        coords.z
    )

    local streetName = GetStreetNameFromHashKey(
        streetHash
    )

    local zone = GetLabelText(
        GetNameOfZone(
            coords.x,
            coords.y,
            coords.z
        )
    )

    return streetName, zone
end

function PlayRadioMessage()

    if not CurrentJob.delivery then
        return
    end

    if not CurrentJob then return end

    local playerData = ESX.GetPlayerData()

    local playerName =
        playerData.firstName
        and (
            playerData.firstName
            .. ' '
            .. playerData.lastName
        )
        or GetPlayerName(PlayerId())

    local streetName, zone =
        GetDeliveryLocation(
            CurrentJob.delivery
        )

    local randomMessage =
        Config_job.RadioMessages[
            math.random(
                #Config_job.RadioMessages
            )
        ]

    local finalMessage = string.format(
        randomMessage,
        playerName,
        streetName,
        zone
    )

    PlaySoundFrontend(
        -1,
        'Menu_Accept',
        'Phone_SoundSet_Default',
        true
    )

    BeginTextCommandPrint('STRING')

    AddTextComponentSubstringPlayerName(
        ('~y~[RADIO LOGISTICA]~s~ %s')
        :format(finalMessage)
    )

    EndTextCommandPrint(8000, true)
end

function SendAccidentAlert()

    if AccidentTriggered then return end

    AccidentTriggered = true

    local messages =
    CurrentJob
    and CurrentJob.type == 'maritime'
    and Config_job.MaritimeAlerts
    or Config_job.AlertMessages

    local randomMessage =
        messages[
            math.random(#messages)
        ]

    ExecuteCommand(('%s %s'):format(
        Config_job.AlertCommand,
        randomMessage
    ))

    BeginTextCommandPrint('STRING')

    AddTextComponentSubstringPlayerName(
        '~r~El trabajo fue cancelado.'
    )

    EndTextCommandPrint(6000, true)

    Cleanup()
end

-- =========================
-- RADIO MARITIMA FUNCION
-- =========================

function PlayMaritimeRadio()

    if not CurrentJob.delivery then
        return
    end

    if not CurrentJob then return end

    local playerData = ESX.GetPlayerData()

    local playerName =
        playerData.firstName
        and (
            playerData.firstName
            .. ' '
            .. playerData.lastName
        )
        or GetPlayerName(PlayerId())

    local streetName, zone =
        GetDeliveryLocation(
            CurrentJob.delivery
        )

    local randomMessage =
        Config_job.MaritimeRadioMessages[
            math.random(
                #Config_job.MaritimeRadioMessages
            )
        ]

    local finalMessage = string.format(
        randomMessage,
        playerName,
        streetName,
        zone
    )

    PlaySoundFrontend(
        -1,
        'Menu_Accept',
        'Phone_SoundSet_Default',
        true
    )

    Wait(300)

    PlaySoundFrontend(
        -1,
        '5_SEC_WARNING',
        'HUD_MINI_GAME_SOUNDSET',
        true
    )

    BeginTextCommandPrint('STRING')

    AddTextComponentSubstringPlayerName(
        ('~b~[CONTROL PORTUARIO]~s~ %s')
        :format(finalMessage)
    )

    EndTextCommandPrint(9000, true)
end

-- =========================
-- BLIP
-- =========================

CreateThread(function()

    while not ESX.PlayerLoaded do
        Wait(1000)
    end

    if not HasCorrectJob() then
        return
    end

    MainBlip = AddBlipForCoord(
        Config_job.MainMenu.coords.x,
        Config_job.MainMenu.coords.y,
        Config_job.MainMenu.coords.z
    )

    SetBlipSprite(
        MainBlip,
        Config_job.Blip.sprite
    )

    SetBlipColour(
        MainBlip,
        Config_job.Blip.color
    )

    SetBlipScale(
        MainBlip,
        Config_job.Blip.scale
    )

    SetBlipAsShortRange(MainBlip, true)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(
        Config_job.Blip.name
    )
    EndTextCommandSetBlipName(MainBlip)

end)

-- =========================
-- MENU PRINCIPAL
-- =========================

local function OpenMainMenu()

    ESX.UI.Menu.CloseAll()

    ESX.UI.Menu.Open(
        'default',
        GetCurrentResourceName(),
        'quackjob_menu',
        {
            title = 'QuackJob',
            align = 'center-right',

            elements = {

                {
                    label = 'Trabajos Pesados',
                    value = 'heavy'
                },

                {
                    label = 'Trabajos Maritimos',
                    value = 'maritime'
                },

                {
                    label = 'Obtener Licencia',
                    value = 'license'
                }
            }

        },

        function(data, menu)

            local value = data.current.value

            -- =========================
            -- LICENCIA
            -- =========================

            if value == 'license' then

                TriggerServerEvent(
                    'rx_quackjob:buyLicense'
                )

                return
            end

            if not HasLicense() then

                Notify(
                    'Necesitas licencia QUACK.'
                )

                return
            end

            if CurrentJob then

                Notify(
                    'Ya tienes un trabajo activo.'
                )

                return
            end

            -- =========================
            -- HEAVY
            -- =========================

            if value == 'heavy' then

                local cfg = Config_job.HeavyJob

                local vehicleHash = LoadModel(
                    cfg.vehicle
                )

                local trailerHash = LoadModel(
                    cfg.trailer
                )

                JobVehicle = CreateVehicle(
                    vehicleHash,
                    cfg.spawn.x,
                    cfg.spawn.y,
                    cfg.spawn.z,
                    cfg.spawn.w,
                    true,
                    false
                )

                JobTrailer = CreateVehicle(
                    trailerHash,
                    cfg.spawn.x,
                    cfg.spawn.y - 12.0,
                    cfg.spawn.z,
                    cfg.spawn.w,
                    true,
                    false
                )

                AttachVehicleToTrailer(
                    JobVehicle,
                    JobTrailer,
                    1.0
                )

                VehicleBlip = CreateMissionBlip(
                    cfg.spawn,
                    477,
                    5,
                    'Unidad RON'
                )

                CurrentJob = {

                    type = 'heavy',
                    delivered = false,
                    routeAssigned = false,
                
                    startedAt = 0,
                
                    maxTime =
                        Config_job.DeliveryTime.heavy
                        * 60
                }

                Notify(
                    'Entrega pesada asignada.'
                )

                DeliveryStarted = true
                CargoHealth = 100.0
                PlayRadioMessage()
            end

            -- =========================
            -- MARITIME
            -- =========================

            if value == 'maritime' then

                local cfg = Config_job.MaritimeJob

                local vehicleHash = LoadModel(
                    cfg.vehicle
                )

                JobVehicle = CreateVehicle(
                    vehicleHash,
                    cfg.spawn.x,
                    cfg.spawn.y,
                    cfg.spawn.z,
                    cfg.spawn.w,
                    true,
                    false
                )

                VehicleBlip = CreateMissionBlip(
                    cfg.spawn,
                    410,
                    3,
                    'Remolcador QUACK'
                )

                CurrentJob = {

                    type = 'maritime',
                    delivered = false,
                    routeAssigned = false,
                
                    startedAt = 0,
                
                    maxTime =
                        Config_job.DeliveryTime.maritime
                        * 60
                }

                Notify(
                    'Ruta maritima asignada.'
                )

                DeliveryStarted = true
                CargoHealth = 100.0

                CurrentJob.startedAt =
                GetGameTimer()

                PlayMaritimeRadio()
            end

        end,

        function(data, menu)
            menu.close()
        end
    )
end

-- =========================
-- MARKER MENU
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if HasCorrectJob() then

            local ped = PlayerPedId()

            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                Config_job.MainMenu.coords.x,
                Config_job.MainMenu.coords.y,
                Config_job.MainMenu.coords.z
            ))

            if dist <= 20.0 then

                sleep = 0

                DrawMarker(
                    Config_job.MainMenu.marker,
                    Config_job.MainMenu.coords.x,
                    Config_job.MainMenu.coords.y,
                    Config_job.MainMenu.coords.z - 0.95,
                    0.0,0.0,0.0,
                    0.0,0.0,0.0,
                    1.5,
                    1.5,
                    1.0,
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

                if dist <= 2.0 then

                    ESX.ShowHelpNotification(
                        'Presiona ~INPUT_CONTEXT~ para abrir QuackJob'
                    )

                    if IsControlJustReleased(0, 38) then
                        OpenMainMenu()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- ENTREGA HEAVY
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and CurrentJob.type == 'heavy'
        and CurrentJob.delivery
        and not CurrentJob.delivered then

            local ped = PlayerPedId()

            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                CurrentJob.delivery.x,
                CurrentJob.delivery.y,
                CurrentJob.delivery.z
            ))

            if dist <= 30.0 then

                sleep = 0

                DrawMarker(
                    1,
                    CurrentJob.delivery.x,
                    CurrentJob.delivery.y,
                    CurrentJob.delivery.z - 1.0,
                    0.0,0.0,0.0,
                    0.0,0.0,0.0,
                    8.0,
                    8.0,
                    1.0,
                    255,
                    100,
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

                if dist <= 10.0 then

                    if not IsVehicleAttachedToTrailer(
                        JobVehicle
                    ) then

                        CurrentJob.delivered = true

                        RemoveBlip(DeliveryBlip)

                        ReturnBlip = CreateMissionBlip(
                            Config_job.HeavyJob.spawn,
                            68,
                            2,
                            'Regresar Camion'
                        )

                        Notify(
                            'Trailer entregado, regresa el camion.'
                        )
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- ENTREGA MARITIMA
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and CurrentJob.type == 'maritime'
        and CurrentJob.delivery
        and not CurrentJob.delivered then

            local ped = PlayerPedId()

            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                CurrentJob.delivery.x,
                CurrentJob.delivery.y,
                CurrentJob.delivery.z
            ))

            if dist <= 25.0 then

                sleep = 0

                DrawMarker(
                    35,
                    CurrentJob.delivery.x,
                    CurrentJob.delivery.y,
                    CurrentJob.delivery.z,
                    0.0,0.0,0.0,
                    0.0,0.0,0.0,
                    15.0,
                    15.0,
                    15.0,
                    0,
                    100,
                    255,
                    180,
                    false,
                    true,
                    2,
                    false,
                    nil,
                    nil,
                    false
                )

                if dist <= 12.0 then

                    PlaySoundFrontend(
                        -1,
                        'ScreenFlash',
                        'MissionFailedSounds',
                        true
                    )

                    CurrentJob.delivered = true

                    RemoveBlip(DeliveryBlip)

                    ReturnBlip = CreateMissionBlip(
                        Config_job.MaritimeJob.spawn,
                        68,
                        2,
                        'Regresar Remolcador'
                    )

                    Notify(
                        'Carga entregada, vuelve al puerto.'
                    )
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- RETORNO
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and CurrentJob.delivered then

            local returnCoords =
                CurrentJob.type == 'heavy'
                and Config_job.HeavyJob.spawn
                or Config_job.MaritimeJob.spawn

            local ped = PlayerPedId()

            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                returnCoords.x,
                returnCoords.y,
                returnCoords.z
            ))

            if dist <= 20.0 then

                sleep = 0

                DrawMarker(
                    1,
                    returnCoords.x,
                    returnCoords.y,
                    returnCoords.z - 1.0,
                    0.0,0.0,0.0,
                    0.0,0.0,0.0,
                    6.0,
                    6.0,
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

                if dist <= 5.0 then

                    ESX.ShowHelpNotification(
                        'Presiona ~INPUT_CONTEXT~ para finalizar'
                    )

                    if IsControlJustReleased(0, 38) then

                        local basePayment = math.random(

                        Config_job.Payment[
                            CurrentJob.type
                        ].min,
                    
                        Config_job.Payment[
                            CurrentJob.type
                        ].max
                    )
                    
                        local payment = basePayment
                        
                        -- =========================
                        -- DAÑO
                        -- =========================
                        
                        local damagePenalty = math.floor(
                            (100 - CargoHealth) * 0.35
                        )
                        
                        payment = payment * (
                            1 - (damagePenalty / 100)
                        )
                        
                        -- =========================
                        -- TIEMPO
                        -- =========================
                        
                        local elapsed = math.floor(
                            (
                                GetGameTimer()
                                - CurrentJob.startedAt
                            ) / 1000
                        )
                        
                        local bonusPercent = 0
                        local latePercent = 0
                        
                        if elapsed <= CurrentJob.maxTime then
                        
                            local multiplier =
                                Config_job.FastDeliveryBonus[
                                    CurrentJob.type
                                ]
                        
                            bonusPercent = math.floor(
                                (multiplier - 1.0) * 100
                            )
                        
                            payment = payment * multiplier
                        
                        else
                        
                            local multiplier =
                                Config_job.LatePenalty[
                                    CurrentJob.type
                                ]
                        
                            latePercent = math.floor(
                                (1.0 - multiplier) * 100
                            )
                        
                            payment = payment * multiplier
                        end
                        
                        payment = math.floor(payment)
                        
                        TriggerServerEvent(
                            'rx_transport:pay',
                            payment
                        )
                        
                        ShowPaymentSummary({
                        
                            base = basePayment,
                        
                            damagePenalty =
                                damagePenalty,
                        
                            timeBonus =
                                bonusPercent,
                        
                            timePenalty =
                                latePercent,
                        
                            final = payment
                        })

                        Notify(
                            'Trabajo finalizado.'
                        )
                        
                        -- TP trabajo maritimo
                        if CurrentJob.type == 'maritime' then
                        
                            DoScreenFadeOut(1000)
                        
                            while not IsScreenFadedOut() do
                                Wait(0)
                            end
                        
                            SetEntityCoords(
                                PlayerPedId(),
                                1297.9608,
                                -3326.6921,
                                5.9065
                            )
                        
                            SetEntityHeading(
                                PlayerPedId(),
                                257.1013
                            )
                        
                            Wait(1000)
                        
                            DoScreenFadeIn(1000)
                        end
                        
                        Cleanup()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- WARNING SYSTEM
-- =========================

CreateThread(function()

    while true do

        Wait(1500)

        if CurrentJob
        and JobVehicle
        and DoesEntityExist(JobVehicle)
        and not CurrentJob.delivered then

            local ped = PlayerPedId()

            if not IsPedInVehicle(
                ped,
                JobVehicle,
                false
            ) then

                local coords = GetEntityCoords(ped)

                local vehCoords = GetEntityCoords(
                    JobVehicle
                )

                local dist = #(coords - vehCoords)

                if dist >= 12.0 then

                    local timer = GetGameTimer()

                    if (timer - WarningCooldown)
                    >= 10000 then

                        WarningCooldown = timer

                        BeginTextCommandPrint(
                            'STRING'
                        )

                        AddTextComponentSubstringPlayerName(
                            CurrentJob.type == 'maritime'
                            and '~r~Regresa al remolcador.'
                            or '~r~Regresa al vehiculo.'
                        )

                        EndTextCommandPrint(
                            5000,
                            true
                        )

                        PlaySoundFrontend(
                            -1,
                            'ATM_WINDOW',
                            'HUD_FRONTEND_DEFAULT_SOUNDSET',
                            true
                        )
                    end
                end
            end
        end
    end
end)

-- =========================
-- ACCIDENTES
-- =========================

CreateThread(function()

    while true do

        Wait(2000)

        if CurrentJob then

            if JobVehicle
            and DoesEntityExist(JobVehicle) then

                if IsEntityDead(JobVehicle)
                or GetEntityHealth(JobVehicle)
                <= 0 then

                    SendAccidentAlert()
                end
            end

            if JobTrailer
            and DoesEntityExist(JobTrailer) then

                if IsEntityDead(JobTrailer)
                or GetEntityHealth(JobTrailer)
                <= 0 then

                    SendAccidentAlert()
                end
            end
        end
    end
end)

-- =========================
-- ASIGNAR RUTA AL SUBIR
-- =========================

CreateThread(function()

    while true do

        Wait(1000)

        if CurrentJob
        and not CurrentJob.routeAssigned
        and JobVehicle
        and DoesEntityExist(JobVehicle) then

            local ped = PlayerPedId()

            if IsPedInVehicle(
                ped,
                JobVehicle,
                false
            ) then

                CurrentJob.routeAssigned = true

                if VehicleBlip then
                    RemoveBlip(VehicleBlip)
                    VehicleBlip = nil
                end

                local cfg =
                    CurrentJob.type == 'heavy'
                    and Config_job.HeavyJob
                    or Config_job.MaritimeJob

                local delivery =
                    cfg.deliveries[
                        math.random(
                            #cfg.deliveries
                        )
                    ]

                CurrentJob.delivery =
                    delivery

                DeliveryBlip =
                    CreateMissionBlip(
                        delivery,

                        CurrentJob.type
                        == 'maritime'
                        and 410
                        or 1,

                        CurrentJob.type
                        == 'maritime'
                        and 3
                        or 5,

                        CurrentJob.type
                        == 'maritime'
                        and 'Entrega Maritima'
                        or 'Entrega RON'
                    )

                DeliveryStarted = true
                CargoHealth = 100.0

                if CurrentJob.type
                == 'maritime' then

                    PlayMaritimeRadio()

                else

                    PlayRadioMessage()
                end

                Notify(
                    'Ruta asignada correctamente.'
                )
            end
        end
    end
end)