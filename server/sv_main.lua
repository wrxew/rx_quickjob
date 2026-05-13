ESX = exports['es_extended']:getSharedObject()

RegisterNetEvent('rx_transport:pay', function(amount)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)

    if not xPlayer then return end

    xPlayer.addMoney(math.floor(amount))
end)