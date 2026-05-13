-- client/npc_workers.lua

local WorkerPeds = {}

local WorkerLocations = {

    vec4(1228.9333, -3263.8542, 5.5155, 72.1562),
    vec4(1228.7108, -3258.9072, 5.5155, 68.5762),
    vec4(1216.0463, -3249.7681, 5.5155, 62.0128),
    vec4(1223.8143, -3306.0457, 5.5149, 263.5141),
    vec4(1215.1698, -3305.2444, 5.5155, 78.5077),
    vec4(1198.3956, -3284.3452, 5.5155, 9.4214),
    vec4(1196.5308, -3272.6775, 7.0878, 266.4525),
    vec4(1196.3025, -3265.1162, 7.0878, 82.6798),    
    vec4(1199.7830, -3316.8584, 5.5155, 347.7209),
    vec4(1191.3331, -3311.0417, 5.5155, 175.5964),
    vec4(1195.4159, -3316.8347, 5.5155, 5.4864),
    vec4(1187.2550, -3316.6211, 5.5155, 94.4243),
    vec4(1191.5022, -3304.0293, 7.0878, 174.0031),
    vec4(1181.6348, -3306.7236, 6.0295, 73.1599),
    vec4(1187.6208, -3278.4495, 7.0878, 262.5953),
    vec4(1189.7225, -3260.8164, 7.0878, 7.4607),
    vec4(1214.0094, -3260.0022, 7.0803, 216.2225),
    vec4(1201.0549, -3252.4797, 7.0878, 8.5221),
    vec4(1278.9155, -3313.2693, 5.9021, 353.3871),
    vec4(1269.2725, -3314.0710, 5.9513, 329.1465),
    vec4(1249.3594, -3128.9150, 6.0300, 248.8386),
    vec4(1263.7417, -3133.5715, 5.9014, 89.0272),
    vec4(1222.7567, -3228.3081, 6.0295, 100.5381),
    vec4(1237.0640, -3304.8979, 7.0878, 5.2743)

}

local WorkerModels = {

    's_m_m_dockwork_01',
    's_m_y_dockwork_01',
    's_m_y_construct_01',
    's_m_m_gentransport'
}

local WorkerScenarios = {

    -- Logistica
    'WORLD_HUMAN_CLIPBOARD',
    'WORLD_HUMAN_STAND_IMPATIENT',
    'WORLD_HUMAN_MOBILE_FILM_SHOCKING',
    'WORLD_HUMAN_BINOCULARS',

    -- Descanso
    'WORLD_HUMAN_AA_SMOKE',
    'WORLD_HUMAN_SMOKING',
    'WORLD_HUMAN_DRINKING',
    'WORLD_HUMAN_STUPOR',

    -- Guardia / Supervisión
    'WORLD_HUMAN_GUARD_STAND',
    'WORLD_HUMAN_COP_IDLES',
    'WORLD_HUMAN_LEANING',

    -- Mecánica / Patio
    'WORLD_HUMAN_VEHICLE_MECHANIC',
    'PROP_HUMAN_BUM_BIN',
    'WORLD_HUMAN_MAID_CLEAN',

    -- Operadores
    'WORLD_HUMAN_WINDOW_SHOP_BROWSE',
    'WORLD_HUMAN_STAND_MOBILE',
    'WORLD_HUMAN_CLIPBOARD_FACILITY',

    -- Extras industriales
    'WORLD_HUMAN_SECURITY_SHINE_TORCH',
    'WORLD_HUMAN_INSPECT_CROUCH',
    'CODE_HUMAN_MEDIC_KNEEL',

    -- Ambiente
    'WORLD_HUMAN_HANG_OUT_STREET',
    'WORLD_HUMAN_PARTYING',
    'WORLD_HUMAN_DRUG_DEALER_HARD'
}

local WorkerDialogues = {

    'Oye cuidado con esa carga.',
    'Hoy llegaron mas entregas de lo normal.',
    'El jefe quiere todo entregado antes del anochecer.',
    'Dicen que un conductor destruyo otro trailer ayer.',
    'La logistica nunca duerme en Quack.',
    'Mientras no choquen los camiones, todo bien.',
    'Necesitamos mas conductores para rutas largas.',
    'Esas cajas no se moveran solas.',
    'Los trailers pesados siempre llegan tarde.',
    'Cuidado al maniobrar en el patio.',
    'Ayer perdieron una carga completa en autopista.',
    'Transportes Quack mueve media ciudad.',
    'El puerto esta mas lleno que nunca hoy.',
    'Asegura bien la carga antes de salir.',
    'Otro dia mas sobreviviendo al trafico de Los Santos.',
    'No tendras una feria que me prestes?'
}

local LastDialogue = 0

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

-- =========================
-- CREAR NPCS
-- =========================

CreateThread(function()

    for _, coords in pairs(WorkerLocations) do

        local model = WorkerModels[
            math.random(#WorkerModels)
        ]

        local hash = LoadModel(model)

        local ped = CreatePed(
            4,
            hash,
            coords.x,
            coords.y,
            coords.z - 1.0,
            coords.w,
            false,
            true
        )

        SetEntityInvincible(ped, true)
        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)

        local scenario = WorkerScenarios[
            math.random(#WorkerScenarios)
        ]

        TaskStartScenarioInPlace(
            ped,
            scenario,
            0,
            true
        )

        table.insert(WorkerPeds, ped)
    end
end)

-- =========================
-- DIALOGOS
-- =========================

CreateThread(function()

    while true do

        local sleep = 2000

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for _, worker in pairs(WorkerPeds) do

            if DoesEntityExist(worker) then

                local npcCoords = GetEntityCoords(worker)

                local dist = #(coords - npcCoords)

                if dist <= 1.0 then

                    sleep = 1000

                    local timer = GetGameTimer()

                    if (timer - LastDialogue) >= 12000 then

                        LastDialogue = timer

                        local text = WorkerDialogues[
                            math.random(#WorkerDialogues)
                        ]

                        ShowSubtitle(
                            ('~y~Trabajador:~s~ %s')
                            :format(text),
                            5000
                        )

                        PlayPedAmbientSpeechNative(
                            worker,
                            'GENERIC_HI',
                            'SPEECH_PARAMS_FORCE'
                        )
                    end
                end
            end
        end

        Wait(sleep)
    end
end)