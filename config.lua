Config = {}

Config.RentalTime = {
    time = 60,
    label = "1 heure"
}

Config.Notifications = {
    warningTime = 10,
    reminderTime = 5,
}

Config.RentalShops = {
    {
        name = "Location Premium",
        coords = vector3(-1414.0989, -534.1255, 30.4150),
        blip = {
            sprite = 811,
            color = 15,
            scale = 0.8,
            label = "Location de véhicules"
        },
        ped = {
            model = "a_m_m_business_01",
            coords = vector3(-1414.0989, -534.1255, 30.4150),
            heading = 308.1220,
        },
        camera = {
            coords = vector3(-1406.5185546875, -535.0520629882813, 30.78338623046875),
            rotation = vector3(0.22775797545909, 6.670105356931799e-9, 69.19290924072266),
            fov = 45.0,
            freeze = true,
            invisible = true,
            dof = true,
            dofStrength = 0.8,
            centerOfHorizon = vector4(-1410.1123046875, -532.2998046875, 30.87923049926757, 213.54483032226563)
        },
        spawnPoint = vector3(-1410.1123046875, -532.2998046875, 30.87923049926757),
        spawnHeading = 213.0,
        radius = 10.0,
    },

    {
        name = "Location Premium (Centre)",
        coords = vector3(430.8406, -657.5314, 28.7472),
        blip = {
            sprite = 811,
            color = 15,
            scale = 0.8,
            label = "Location de véhicules"
        },
        ped = {
            model = "a_m_m_business_01",
            coords = vector3(430.8406, -657.5314, 27.7472),
            heading = 458.1220,
        },
        camera = {
            coords = vector3(425.0049, -654.8860, 28.5004),
            rotation = vector3(0.22775797545909, 6.670105356931799e-9, 69.19290924072266),
            fov = 45.0,
            freeze = true,
            invisible = true,
            dof = true,
            dofStrength = 0.8,
            centerOfHorizon = vector4(425.8002, -653.9272, 28.5004, 213.0)
        },
        spawnPoint = vector3(417.2276, -652.7191, 28.5003),
        spawnHeading = 213.0,
        radius = 10.0,
    },
}

Config.Vehicles = {
    {
        model = "brioso2",
        name = "Benefactor Panto",
        price = 500,
        image = "brioso2.png"
    },
    {
        model = "baller4",
        name = "Weeny Issi",
        price = 600,
        image = "baller4.png"
    },
    {
        model = "club",
        name = "Declasse Asea",
        price = 800,
        image = "club.png"
    },
    {
        model = "comet6",
        name = "Declasse Premier",
        price = 850,
        image = "comet6.png"
    },
    {
        model = "cyclone",
        name = "Vapid Dominator",
        price = 1500,
        image = "cyclone.png"
    },
    {
        model = "feltzer2",
        name = "Bravado Buffalo",
        price = 1600,
        image = "feltzer2.png"
    },
    {
        model = "granger2",
        name = "Grotti Carbonizzare",
        price = 2500,
        image = "granger2.png"
    },
        {
        model = "habanero",
        name = "Benefactor Panto",
        price = 500,
        image = "habanero.png"
    },
    {
        model = "panto",
        name = "Weeny Issi",
        price = 600,
        image = "panto.png"
    },
    {
        model = "raiden",
        name = "Declasse Asea",
        price = 800,
        image = "raiden.png"
    },
    {
        model = "premier",
        name = "Declasse Premier",
        price = 850,
        image = "premier.png"
    },
    {
        model = "rebel2",
        name = "Vapid Dominator",
        price = 1500,
        image = "rebel2.png"
    },
    {
        model = "rocoto",
        name = "Bravado Buffalo",
        price = 1600,
        image = "rocoto.png"
    },
    {
        model = "sentinel",
        name = "Grotti Carbonizzare",
        price = 2500,
        image = "sentinel.png"
    },
    {
        model = "stanier",
        name = "Invetero Coquette",
        price = 2800,
        image = "stanier.png"
    },
        {
        model = "tailgater",
        name = "Declasse Premier",
        price = 850,
        image = "tailgater.png"
    },
    {
        model = "prairie",
        name = "Vapid Dominator",
        price = 1500,
        image = "prairie.png"
    },
    {
        model = "buffalo",
        name = "Bravado Buffalo",
        price = 1600,
        image = "buffalo.png"
    },
}

Config.Animations = {
    giveKeys = {
        dict = "mp_common",
        anim = "givetake1_a",
        duration = 3000,
        flag = 0
    },
    receiveKeys = {
        dict = "mp_common",
        anim = "givetake1_b",
        duration = 3000,
        flag = 0
    }
}

Config.Sounds = {
    keyGrab = "PICK_UP",
    notification = "TEXT_ARRIVE_TONE",
    confirm = "SELECT",
    error = "ERROR"
}

function Config:GetVehicleCamera(vehicleModel, shopIndex)
    local shop = Config.RentalShops[shopIndex or 1]
    return {
        Vehicle = GetHashKey(vehicleModel),
        Gamertags = true,
        CamCoords = shop.camera.coords,
        Freeze = true,
        Invisible = true,
        CamRot = shop.camera.rotation,
        Fov = shop.camera.fov,
        COH = shop.camera.centerOfHorizon,
        Dof = true,
        DofStrength = 0.8
    }
end

