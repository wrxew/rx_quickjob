local ESX = exports['es_extended']:getSharedObject()

RegisterNetEvent('rx_quackjob:buyLicense', function()

    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)

    if not xPlayer then return end

    local count = exports.ox_inventory:GetItemCount(
        src,
        Config_job.LicenseItem
    )

    if count > 0 then

        TriggerClientEvent(
            'esx:showNotification',
            src,
            'Ya tienes esta licencia.'
        )

        return
    end

    if xPlayer.getMoney() < Config_job.LicensePrice then

        TriggerClientEvent(
            'esx:showNotification',
            src,
            'No tienes suficiente dinero.'
        )

        return
    end

    xPlayer.removeMoney(
        Config_job.LicensePrice
    )

    exports.ox_inventory:AddItem(
        src,
        Config_job.LicenseItem,
        1
    )

    TriggerClientEvent(
        'esx:showNotification',
        src,
        'Licencia QUACK obtenida.'
    )
end)