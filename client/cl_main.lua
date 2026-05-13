local ESX = exports['es_extended']:getSharedObject()

local CurrentJob = nil

local DeliveryBlip = nil
local VehicleBlip = nil
local ReturnBlip = nil

local SpawnedVehicle = nil
local SpawnedTrailer = nil
local SpawnedProp = nil

local JobPed = nil

local WarningCooldown = 0
local LastDialogue = 0
local RadioMessagePlayed = false
local AccidentTriggered = false

local Cleanup
local CleanupPayment

local CargoHealth = 100.0
local DeliveryTimer = 0
local DeliveryStarted = false

local CarryingPackage = false
local DeliveryPackage = nil

local RemainingPackages = 0
-- =========================
-- UTILS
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

local function ShowSubtitle(text, duration)

    BeginTextCommandPrint('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandPrint(duration or 5000, true)
end

local function CreateMissionBlip(coords, sprite, color, text)

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)

    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, color)
    SetBlipScale(blip, 0.9)
    SetBlipRoute(blip, true)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(text)
    EndTextCommandSetBlipName(blip)

    return blip
end

local function CalculatePayment(jobType, startCoords, endCoords)

    local dist = #(vec3(startCoords.x, startCoords.y, startCoords.z)
        - vec3(endCoords.x, endCoords.y, endCoords.z))

    local base = Config.Payment.Base[jobType]
    local perMeter = Config.Payment.PerMeter[jobType]
    local multiplier = Config.Payment.TimeMultiplier[jobType]

    local amount = (base + (dist * perMeter)) * multiplier

    amount = math.floor(amount)

    amount = math.max(amount, Config.Payment.Min[jobType])
    amount = math.min(amount, Config.Payment.Max[jobType])

    return amount
end

local function GetCharacterName()

    local playerData = ESX.GetPlayerData()

    if playerData
    and playerData.firstName
    and playerData.lastName then

        return (playerData.firstName .. ' ' .. playerData.lastName)
    end

    return GetPlayerName(PlayerId())
end

function PickupDeliveryPackage()

    if CarryingPackage then return end

    local ped = PlayerPedId()

    local model = LoadModel('prop_cs_cardbox_01')

    DeliveryPackage = CreateObject(
        model,
        0.0,
        0.0,
        0.0,
        true,
        true,
        false
    )

    AttachEntityToEntity(
        DeliveryPackage,
        ped,
        GetPedBoneIndex(ped, 57005),
        0.25,
        0.0,
        -0.05,
        0.0,
        270.0,
        90.0,
        true,
        true,
        false,
        true,
        1,
        true
    )

    RequestAnimDict(
        'anim@heists@box_carry@'
    )

    while not HasAnimDictLoaded(
        'anim@heists@box_carry@'
    ) do
        Wait(0)
    end

    TaskPlayAnim(
        ped,
        'anim@heists@box_carry@',
        'idle',
        8.0,
        -8.0,
        -1,
        49,
        0,
        false,
        false,
        false
    )

    CarryingPackage = true

    Notify('Tomaste el paquete.')
end

function DropDeliveryPackage()

    local ped = PlayerPedId()

    ClearPedTasks(ped)

    if DeliveryPackage
    and DoesEntityExist(DeliveryPackage) then

        DeleteEntity(DeliveryPackage)
    end

    DeliveryPackage = nil
    CarryingPackage = false
end
-- =========================
-- CLEANUP
-- =========================

Cleanup = function()

    if DeliveryBlip then
        RemoveBlip(DeliveryBlip)
        DeliveryBlip = nil
    end

    if VehicleBlip then
        RemoveBlip(VehicleBlip)
        VehicleBlip = nil
    end

    if ReturnBlip then
        RemoveBlip(ReturnBlip)
        ReturnBlip = nil
    end

--[[if SpawnedVehicle and DoesEntityExist(SpawnedVehicle) then
        DeleteEntity(SpawnedVehicle)
        SpawnedVehicle = nil
    end

    if SpawnedTrailer and DoesEntityExist(SpawnedTrailer) then
        DeleteEntity(SpawnedTrailer)
        SpawnedTrailer = nil
    end

    if SpawnedProp and DoesEntityExist(SpawnedProp) then
        DeleteEntity(SpawnedProp)
        SpawnedProp = nil
    end]]--

    RadioMessagePlayed = false
    WarningCooldown = 0
    AccidentTriggered = false

    CurrentJob = nil

    DropDeliveryPackage()
end

CleanupPayment = function()

    if DeliveryBlip then
        RemoveBlip(DeliveryBlip)
        DeliveryBlip = nil
    end

    if VehicleBlip then
        RemoveBlip(VehicleBlip)
        VehicleBlip = nil
    end

    if ReturnBlip then
        RemoveBlip(ReturnBlip)
        ReturnBlip = nil
    end

    if SpawnedVehicle and DoesEntityExist(SpawnedVehicle) then
        DeleteEntity(SpawnedVehicle)
        SpawnedVehicle = nil
    end

    if SpawnedTrailer and DoesEntityExist(SpawnedTrailer) then
        DeleteEntity(SpawnedTrailer)
        SpawnedTrailer = nil
    end

    if SpawnedProp and DoesEntityExist(SpawnedProp) then
        DeleteEntity(SpawnedProp)
        SpawnedProp = nil
    end

    RadioMessagePlayed = false
    WarningCooldown = 0
    AccidentTriggered = false

    CurrentJob = nil
end

-- =========================
-- RADIO
-- =========================

local function PlayRadioMessage()

    if not CurrentJob then return end

    if CurrentJob.type ~= 'medium'
    and CurrentJob.type ~= 'long' then
        return
    end

    local playerName = GetCharacterName()

    local randomMessage = Config.RadioMessages[
        math.random(#Config.RadioMessages)
    ]

    local streetName, zone = GetDeliveryLocation(
        CurrentJob.delivery
    )

    local finalMessage = string.format(
        randomMessage,
        playerName,
        streetName,
        zone
    )

    PlaySoundFrontend(
        -1,
        'End_Squelch',
        'Phone_SoundSet_Default',
        true
    )

    Wait(250)

    PlaySoundFrontend(
        -1,
        '5_SEC_WARNING',
        'HUD_MINI_GAME_SOUNDSET',
        true
    )

    ShowSubtitle(
        ('~y~[RADIO LOGISTICA]~s~ %s'):format(finalMessage),
        8000
    )
end

-- =========================
-- ALERTA ACCIDENTE
-- =========================

local function SendAccidentAlert()

    if AccidentTriggered then return end

    AccidentTriggered = true

    local randomMessage = Config.AlertMessages[
        math.random(#Config.AlertMessages)
    ]

    ExecuteCommand(('%s %s'):format(
        Config.AlertCommand,
        randomMessage
    ))

    ShowSubtitle(
        '~r~Tu vehiculo de transporte fue destruido, el trabajo fue cancelado.',
        7000
    )

    PlaySoundFrontend(
        -1,
        'Bed',
        'WastedSounds',
        true
    )

    Cleanup()
end

-- =========================
-- PED
-- =========================

CreateThread(function()

    local model = LoadModel(Config.Ped.model)

    JobPed = CreatePed(
        4,
        model,
        Config.Ped.coords.x,
        Config.Ped.coords.y,
        Config.Ped.coords.z - 1.0,
        Config.Ped.coords.w,
        false,
        true
    )

    FreezeEntityPosition(JobPed, true)
    SetEntityInvincible(JobPed, true)
    SetBlockingOfNonTemporaryEvents(JobPed, true)

end)

-- =========================
-- MENU
-- =========================

local function OpenTransportMenu()

    ESX.UI.Menu.CloseAll()

    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'transport_menu', {
        title = 'Trabajos',
        align = 'center-right',
        elements = {

            { label = 'Trabajo Rapido', value = 'quick' },
            { label = 'Trabajo Medio', value = 'medium' },
            { label = 'Trabajo Largo', value = 'long' }

        }

    }, function(data, menu)

        menu.close()

        if CurrentJob then
            Notify('Ya tienes un trabajo activo.')
            return
        end

        local typeJob = data.current.value
        local jobData = Config.Jobs[typeJob]

        local spawn = jobData.vehicleSpawns[
            math.random(#jobData.vehicleSpawns)
        ]

        local delivery = jobData.deliveries[
            math.random(#jobData.deliveries)
        ]

        local vehicleHash = LoadModel(jobData.vehicle)

        SpawnedVehicle = CreateVehicle(
            vehicleHash,
            spawn.x,
            spawn.y,
            spawn.z,
            spawn.w,
            true,
            false
        )

        SetVehicleOnGroundProperly(SpawnedVehicle)

        if typeJob == 'long' then

            local trailerHash = LoadModel(jobData.trailer)

            SpawnedTrailer = CreateVehicle(
                trailerHash,
                spawn.x,
                spawn.y - 8.0,
                spawn.z,
                spawn.w,
                true,
                false
            )

            AttachVehicleToTrailer(
                SpawnedVehicle,
                SpawnedTrailer,
                1.0
            )
        end

        VehicleBlip = CreateMissionBlip(
            spawn,
            jobData.blip,
            3,
            'Vehiculo de Trabajo'
        )

        CurrentJob = {
            type = typeJob,
            delivery = delivery,
            start = spawn,
            delivered = false,
            startedAt = 0,
            maxTime = Config.DeliveryTime[typeJob] * 60,
            packages = typeJob == 'quick'
                and math.random(
                    Config.QuickJobPackages.min,
                    Config.QuickJobPackages.max
                ) or 1,
        }

        CurrentJob.startedAt = GetGameTimer()
        DeliveryStarted = true
        CargoHealth = 100.0

        Notify('Ve por el vehiculo.')

    end, function(data, menu)
        menu.close()
    end)
end

-- =========================
-- MENU MARKER
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        local dist = #(coords - vec3(
            Config.Menu.coords.x,
            Config.Menu.coords.y,
            Config.Menu.coords.z
        ))

        if dist <= Config.DrawDistance then

            sleep = 0

            DrawMarker(
                Config.Marker.type,
                Config.Menu.coords.x,
                Config.Menu.coords.y,
                Config.Menu.coords.z - 0.95,
                0.0,0.0,0.0,
                0.0,0.0,0.0,
                Config.Marker.size.x,
                Config.Marker.size.y,
                Config.Marker.size.z,
                Config.Marker.color.r,
                Config.Marker.color.g,
                Config.Marker.color.b,
                Config.Marker.color.a,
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
                    'Presiona ~INPUT_CONTEXT~ para abrir trabajos'
                )

                if IsControlJustReleased(0, 38) then
                    OpenTransportMenu()
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- RESUMEN DE PAGO
-- =========================

local function ShowPaymentSummary(data)

    local lines = {
        '~b~===== RESUMEN DE ENTREGA =====~s~',
        ('Pago Base: ~g~$%s~s~'):format(data.base),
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

    local finalText = table.concat(lines, '\n')

    BeginTextCommandPrint('STRING')
    AddTextComponentSubstringPlayerName(finalText)
    EndTextCommandPrint(12000, true)
end

-- =========================
-- BLIP TRABAJO
-- =========================

CreateThread(function()

    local blip = AddBlipForCoord(
        Config.JobCenterBlip.coords.x,
        Config.JobCenterBlip.coords.y,
        Config.JobCenterBlip.coords.z
    )

    SetBlipSprite(blip, Config.JobCenterBlip.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, Config.JobCenterBlip.scale)
    SetBlipColour(blip, Config.JobCenterBlip.color)
    SetBlipAsShortRange(blip, true)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.JobCenterBlip.name)
    EndTextCommandSetBlipName(blip)

end)

-- =========================
-- ENTRADA VEHICULO
-- =========================

CreateThread(function()

    while true do

        Wait(1000)

        if CurrentJob and SpawnedVehicle then

            local ped = PlayerPedId()

            if IsPedInVehicle(ped, SpawnedVehicle, false) then

                if VehicleBlip then
                    RemoveBlip(VehicleBlip)
                    VehicleBlip = nil
                end

                if not DeliveryBlip
                and not CurrentJob.delivered then

                    DeliveryBlip = CreateMissionBlip(
                        CurrentJob.delivery,
                        1,
                        5,
                        'Punto de Entrega'
                    )

                    Notify('Entrega marcada en el GPS.')

                    if CurrentJob.type == 'quick' then

                        RemainingPackages = CurrentJob.packages
                    
                        ShowSubtitle(
                            ('~y~Paquetes a entregar:~s~ %s')
                            :format(RemainingPackages),
                            6000
                        )
                    end

                    if not RadioMessagePlayed then
                        RadioMessagePlayed = true
                        PlayRadioMessage()
                    end
                end
            end
        end
    end
end)

-- =========================
-- ENTREGA
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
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
                    5.0,
                    5.0,
                    1.0,
                    0,
                    255,
                    0,
                    150,
                    false,
                    true,
                    2,
                    false,
                    nil,
                    nil,
                    false
                )

                if dist <= 5.0 then

                    -- QUICK JOB
                    if CurrentJob.type == 'quick' then
                
                        if not CarryingPackage then
                
                            ESX.ShowHelpNotification(
                                'Debes recoger el paquete del vehiculo.'
                            )
                
                            Wait(0)
                            goto continue
                        end
                    end

                    ESX.ShowHelpNotification(
                        'Presiona ~INPUT_CONTEXT~ para ~r~descargar'
                    )

                    if IsControlJustReleased(0, 38) then

                        local propModel = Config.Props[
                            CurrentJob.type
                        ]

                        local hash = LoadModel(propModel)

                        local vehCoords = GetEntityCoords(SpawnedVehicle)
                        local vehForward = GetEntityForwardVector(SpawnedVehicle)

                        -- Posición lateral del vehículo
                        local propX = vehCoords.x + (-vehForward.y * 3.0)
                        local propY = vehCoords.y + (vehForward.x * 3.0)
                        local propZ = vehCoords.z

                        SpawnedProp = CreateObject(
                            hash,
                            propX,
                            propY,
                            propZ,
                            true,
                            true,
                            false
                        )

                        SetEntityHeading(
                            SpawnedProp,
                            GetEntityHeading(SpawnedVehicle)
                        )

                        PlaceObjectOnGroundProperly(SpawnedProp)
                        FreezeEntityPosition(SpawnedProp, true)

                        if CurrentJob.type == 'quick' then
                            DropDeliveryPackage()
                        end

                        if CurrentJob.type == 'quick' then

                            RemainingPackages = RemainingPackages - 1
                        
                            DropDeliveryPackage()
                        
                            if RemainingPackages > 0 then

                                -- Nuevo destino
                                local jobData = Config.Jobs[CurrentJob.type]
                            
                                CurrentJob.delivery = jobData.deliveries[
                                    math.random(#jobData.deliveries)
                                ]
                            
                                -- Nuevo blip
                                if DeliveryBlip then
                                    RemoveBlip(DeliveryBlip)
                                end
                            
                                DeliveryBlip = CreateMissionBlip(
                                    CurrentJob.delivery,
                                    1,
                                    5,
                                    'Siguiente Entrega'
                                )
                            
                                ShowSubtitle(
                                    (
                                        '~y~Paquetes restantes:~s~ %s\n~b~Nuevo destino asignado.'
                                    ):format(RemainingPackages),
                                    7000
                                )
                            
                                Notify('Nuevo paquete asignado.')

                                Wait(500)

                                goto continue
                            end
                        end
                        
                        CurrentJob.delivered = true

                        if DeliveryBlip then
                            RemoveBlip(DeliveryBlip)
                            DeliveryBlip = nil
                        end

                        ReturnBlip = CreateMissionBlip(
                            Config.ReturnPoint,
                            68,
                            2,
                            'Devolver Vehiculo'
                        )

                        Notify(
                            'Entrega completada, devuelve el vehiculo.'
                        )
                    end
                end
            end
        end
        ::continue::
        Wait(sleep)
    end
end)

-- =========================
-- DEVOLVER VEHICULO
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and CurrentJob.delivered then

            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                Config.ReturnPoint.x,
                Config.ReturnPoint.y,
                Config.ReturnPoint.z
            ))

            if dist <= 30.0 then

                sleep = 0

                DrawMarker(
                    1,
                    Config.ReturnPoint.x,
                    Config.ReturnPoint.y,
                    Config.ReturnPoint.z - 1.0,
                    0.0,0.0,0.0,
                    0.0,0.0,0.0,
                    6.0,
                    6.0,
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

                if dist <= 5.0 then

                    if IsPedInVehicle(
                        ped,
                        SpawnedVehicle,
                        false
                    ) then

                        ESX.ShowHelpNotification(
                            'Presiona ~INPUT_CONTEXT~ para devolver el vehiculo'
                        )

                        if IsControlJustReleased(0, 38) then

                            local basePayment = CalculatePayment(
                                CurrentJob.type,
                                CurrentJob.start,
                                CurrentJob.delivery
                            )

                            local payment = basePayment

                            -- =========================
                            -- DAÑO CARGA
                            -- =========================

                            local damagePenalty = math.floor(
                                (
                                    ((100 - CargoHealth) / 100)
                                    * Config.CargoDamage.MaxPenaltyPercent
                                )
                            )

                            payment = payment * (
                                1 - (damagePenalty / 100)
                            )

                            -- =========================
                            -- TIEMPO
                            -- =========================

                            local elapsed = math.floor(
                                (GetGameTimer() - CurrentJob.startedAt) / 1000
                            )

                            local bonusPercent = 0
                            local latePercent = 0

                            if elapsed <= CurrentJob.maxTime then

                                local multiplier = Config.FastDeliveryBonus[
                                    CurrentJob.type
                                ]

                                bonusPercent = math.floor(
                                    (multiplier - 1.0) * 100
                                )

                                payment = payment * multiplier

                            else

                                local multiplier = Config.LatePenalty[
                                    CurrentJob.type
                                ]

                                latePercent = math.floor(
                                    (1.0 - multiplier) * 100
                                )

                                payment = payment * multiplier
                            end

                            payment = math.floor(payment)

                            -- =========================
                            -- MOSTRAR RESUMEN
                            -- =========================

                            ShowPaymentSummary({
                                base = basePayment,
                                damagePenalty = damagePenalty,
                                timeBonus = bonusPercent,
                                timePenalty = latePercent,
                                final = payment
                            })

                            TriggerServerEvent(
                                'rx_transport:pay',
                                payment
                            )

                            Notify(
                                ('Trabajo finalizado | Pago: $%s')
                                :format(payment)
                            )

                            CleanupPayment()
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- DIALOGOS NPC
-- =========================

CreateThread(function()

    while true do

        local sleep = 2000

        if JobPed
        and DoesEntityExist(JobPed) then

            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            local dist = #(coords - vec3(
                Config.Ped.coords.x,
                Config.Ped.coords.y,
                Config.Ped.coords.z
            ))

            if dist <= Config.PedDialogueDistance then

                sleep = 1000

                local timer = GetGameTimer()

                if (timer - LastDialogue)
                >= Config.PedDialogueCooldown then

                    LastDialogue = timer

                    local randomText = Config.PedDialogues[
                        math.random(#Config.PedDialogues)
                    ]

                    ShowSubtitle(
                        ('~b~Encargado de Quack:~s~ %s')
                        :format(randomText),
                        5000
                    )

                    PlayPedAmbientSpeechNative(
                        JobPed,
                        'GENERIC_HI',
                        'SPEECH_PARAMS_FORCE'
                    )
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- ADVERTENCIA VEHICULO
-- =========================

CreateThread(function()

    while true do

        Wait(1500)

        if CurrentJob
        and CurrentJob.delivery
        and SpawnedVehicle
        and DoesEntityExist(SpawnedVehicle)
        and not CurrentJob.delivered then

            local ped = PlayerPedId()

            if DeliveryBlip then

                if not IsPedInVehicle(
                    ped,
                    SpawnedVehicle,
                    false
                ) then

                    local coords = GetEntityCoords(ped)
                    local vehCoords = GetEntityCoords(
                        SpawnedVehicle
                    )

                    local dist = #(coords - vehCoords)

                    if dist >= 5.0 then

                        local timer = GetGameTimer()

                        if (timer - WarningCooldown)
                        >= 10000 then

                            WarningCooldown = timer

                            ShowSubtitle(
                                '~r~Advertencia:~s~ Regresa al vehiculo de transporte.',
                                5000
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
    end
end)

-- =========================
-- MARCADOR VEHICULO
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and SpawnedVehicle
        and DoesEntityExist(SpawnedVehicle) then

            local ped = PlayerPedId()

            if not IsPedInVehicle(
                ped,
                SpawnedVehicle,
                false
            ) then

                local pCoords = GetEntityCoords(ped)
                local vCoords = GetEntityCoords(SpawnedVehicle)

                local dist = #(pCoords - vCoords)

                if dist <= 80.0 then

                    sleep = 0

                    DrawMarker(
                        24,
                        vCoords.x,
                        vCoords.y,
                        vCoords.z + 3.0,
                        0.0,0.0,0.0,
                        0.0,0.0,0.0,
                        1.0,
                        1.0,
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
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- DETECCION DESTRUCCION
-- =========================

CreateThread(function()

    while true do

        Wait(1500)

        if CurrentJob then

            if SpawnedVehicle
            and DoesEntityExist(SpawnedVehicle) then

                if IsEntityDead(SpawnedVehicle)
                or GetEntityHealth(SpawnedVehicle) <= 0 then

                    SendAccidentAlert()
                end
            end

            if CurrentJob
            and CurrentJob.type == 'long'
            and SpawnedTrailer
            and DoesEntityExist(SpawnedTrailer) then
            
                if IsEntityDead(SpawnedTrailer)
                or GetEntityHealth(SpawnedTrailer) <= 0 then
            
                    SendAccidentAlert()
                end
            end
        end
    end
end)


-- =========================
-- TEXTO LATERAL TIMER
-- =========================

local function DrawTimerText(text, x, y, scale)

    SetTextFont(4)
    SetTextProportional(1)
    SetTextScale(scale or 0.40, scale or 0.40)
    SetTextColour(255, 255, 255, 255)
    SetTextOutline()
    SetTextEntry("STRING")
    AddTextComponentString(text)

    DrawText(x or 0.875, y or 0.185)
end

-- =========================
-- TIMER ENTREGA
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and DeliveryStarted
        and not CurrentJob.delivered then

            sleep = 0

            local elapsed = math.floor(
                (GetGameTimer() - CurrentJob.startedAt) / 1000
            )

            local remaining = CurrentJob.maxTime - elapsed

            if remaining <= 0 then

                ShowSubtitle(
                    '~r~La entrega ha expirado.',
                    6000
                )

                Cleanup()

            else

                local minutes = math.floor(remaining / 60)
                local seconds = remaining % 60

                -- Texto lateral
                DrawTimerText(
                    ('~y~TIEMPO RESTANTE~s~\n~w~%02d:%02d')
                    :format(minutes, seconds),
                    0.875,
                    0.185,
                    0.45
                )

                -- Color dinamico
                if remaining <= 60 then

                    DrawTimerText(
                        ('~r~TIEMPO CRITICO~s~\n~w~%02d:%02d')
                        :format(minutes, seconds),
                        0.875,
                        0.185,
                        0.45
                    )
                elseif remaining <= 180 then

                    DrawTimerText(
                        ('~o~POCO TIEMPO~s~\n~w~%02d:%02d')
                        :format(minutes, seconds),
                        0.875,
                        0.185,
                        0.45
                    )
                end
            end
        end

        Wait(sleep)
    end
end)

-- =========================
-- DAÑO DE CARGA
-- =========================

CreateThread(function()

    while true do

        Wait(Config.CargoDamage.CheckInterval)

        if CurrentJob
        and SpawnedVehicle
        and DoesEntityExist(SpawnedVehicle)
        and not CurrentJob.delivered then

            local engineHealth = GetVehicleEngineHealth(
                SpawnedVehicle
            )

            local bodyHealth = GetVehicleBodyHealth(
                SpawnedVehicle
            )

            local averageHealth = (
                engineHealth + bodyHealth
            ) / 20

            CargoHealth = math.max(
                0,
                math.min(100, averageHealth)
            )

            if Config.CargoDamage.NotifyDamage then

                if CargoHealth <= 75
                and CargoHealth > 50 then

                    ShowSubtitle(
                        '~o~La carga presenta daños leves.',
                        4000
                    )

                elseif CargoHealth <= 50
                and CargoHealth > 25 then

                    ShowSubtitle(
                        '~r~La carga presenta daños moderados.',
                        4000
                    )

                elseif CargoHealth <= 25 then

                    ShowSubtitle(
                        '~r~Carga críticamente dañada.',
                        5000
                    )
                end
            end

            if engineHealth <= Config.CargoDamage.CriticalHealth then

                ShowSubtitle(
                    '~r~La carga fue destruida.',
                    6000
                )

                SendAccidentAlert()
            end
        end
    end
end)

-- =========================
-- RECOGER PAQUETE RAPIDO
-- =========================

CreateThread(function()

    while true do

        local sleep = 1500

        if CurrentJob
        and CurrentJob.type == 'quick'
        and not CurrentJob.delivered
        and SpawnedVehicle
        and DoesEntityExist(SpawnedVehicle)
        and DeliveryBlip then

            local ped = PlayerPedId()

            if not CarryingPackage then

                local rearPos = GetOffsetFromEntityInWorldCoords(
                    SpawnedVehicle,
                    0.0,
                    -3.5,
                    0.0
                )

                local coords = GetEntityCoords(ped)

                local dist = #(
                    coords - rearPos
                )

                if dist <= 8.0 then

                    sleep = 0

                    DrawMarker(
                        2,
                        rearPos.x,
                        rearPos.y,
                        rearPos.z + 0.2,
                        0.0,0.0,0.0,
                        0.0,0.0,0.0,
                        0.25,
                        0.25,
                        0.25,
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

                    if dist <= 1.5 then

                        ESX.ShowHelpNotification(
                            'Presiona ~INPUT_CONTEXT~ para tomar el paquete'
                        )

                        if IsControlJustReleased(0, 38) then
                            PickupDeliveryPackage()
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)