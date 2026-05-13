Config_job = {}

Config_job.JobName = 'miner'

Config_job.LicenseItem = 'quackid'
Config_job.LicensePrice = 10000

Config_job.MainMenu = {
    coords = vec4(1199.1179, -3306.4272, 5.5155, 83.5995),
    marker = 27
}

Config_job.ClothesMenu = {
    coords = vec4(1190.0042, -3306.8264, 5.5155, 4.4262),
    marker = 25
}

Config_job.Blip = {
    sprite = 478,
    color = 5,
    scale = 0.9,
    name = 'QuackJob Logistics'
}

Config_job.HeavyJob = {

    vehicle = 'hauler',
    trailer = 'tanker',

    spawn = vec4(
        1292.5157,
        -3311.7002,
        5.9064,
        179.6670
    ),

    deliveries = {

        vec4(2687.7776,1511.0673,24.5850,180.2655),
        vec4(2794.9468,1520.6552,24.5373,346.7336),
        vec4(2804.7644,1555.7781,24.5370,347.1136),
        vec4(587.9134,2807.4883,41.8523,91.5786),
        vec4(2902.2883,4382.0732,50.3582,7.7915)
    }
}

Config_job.MaritimeJob = {

    vehicle = 'tug',

    spawn = vec4(
        1307.7887,
        -3309.9500,
        1.3422,
        184.9879
    ),

    deliveries = {

        vec4(471.3573,-3401.3960,0.9198,81.4080),
        vec4(-151.3655,-2737.6987,0.5411,88.8775),
        vec4(-268.0468,-2721.1357,0.4354,134.1668),
        vec4(-418.8752,-2430.2283,0.8525,49.2360),
        vec4(-130.8454,-2279.2534,0.9759,89.0944),
        vec4(84.7557,-2451.8694,0.7285,234.0648),
        vec4(-307.9392,-2514.1902,0.7251,232.5882),
        vec4(3866.1265,4493.0679,0.9859,31.0794)
    }
}

-- =========================
-- RADIO LOGISTICA
-- =========================

Config_job.RadioMessages = {

    'Logistica: %s dirijase a %s, zona %s.',
    'Central Quack para %s, nueva entrega en %s.',
    'Transportista %s, proceda hacia %s.',
    'Quack Logistics informa a %s sobre ruta en %s.',
    'Nueva orden para %s, destino %s.'
}

-- =========================
-- RADIO MARITIMA
-- =========================

Config_job.MaritimeRadioMessages = {

    'Central Maritima para %s, dirijase hacia %s, sector %s.',
    'Quack Maritime informa a %s sobre nueva ruta en %s.',
    'Capitan %s, atraque asignado en %s.',
    'Puerto de Los Santos para %s, proceda hacia %s.',
    'Nueva orden maritima para %s, destino %s.',
    'Control portuario informa a %s sobre entrega en %s.'
}

Config_job.MaritimeAlerts = {

    'Emergencia maritima reportada.',
    'Remolcador fuera de servicio.',
    'Accidente naval detectado.',
    'Carga maritima comprometida.',
    'Control portuario solicita apoyo urgente.'
}
-- =========================
-- ALERTAS
-- =========================

Config_job.AlertCommand = 'twt'

Config_job.AlertMessages = {

    'Transportista accidentado, apoyo requerido.',
    'Unidad pesada fuera de servicio.',
    'Carga comprometida por accidente.',
    'Emergencia logistica reportada.',
    'Accidente industrial en ruta.'
}

-- =========================
-- PAYMENT
-- =========================

Config_job.Payment = {

    heavy = {
        min = 4500,
        max = 12000
    },

    maritime = {
        min = 5500,
        max = 15000
    }
}

Config_job.FastDeliveryBonus = {

    heavy = 1.15,
    maritime = 1.25
}

Config_job.LatePenalty = {

    heavy = 0.75,
    maritime = 0.65
}

Config_job.DeliveryTime = {

    heavy = 18,
    maritime = 25
}