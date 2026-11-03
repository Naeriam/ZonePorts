local _, ns = ...

-------------------------------------------------------
-- Localization (English default, Spanish if available)
-- Zone and item names come from the game itself, so
-- they are always in the player's language.
-------------------------------------------------------
local L = {
    TITLE          = "ZonePorts",
    SEARCH         = "Search zone or name",
    YOU_ARE_IN     = "You are in: %s",
    FAVORITES      = "Favorites",
    HOME           = "Home: %s",
    HOME_UNKNOWN   = "Home",
    COSMETIC       = "Decorative hearthstones",
    RANDOM_HEARTH  = "Random hearthstone",
    ANYWHERE       = "Variable destination",
    UNKNOWN        = "Destination to discover",
    UNKNOWN_TIP    = "Use it once and ZonePorts will learn where it takes you.",
    OTHER          = "Other",
    RANDOM_SPOT    = "random spot",
    PORTAL         = "portal",
    IN_BANK        = "in the bank",
    EQUIP_FIRST    = "Click to equip, wait for the cooldown and click again.",
    EQUIPPING      = "Equipping %s. Click again when the cooldown ends.",
    RESTORED       = "Gear restored.",
    LEFT_CLICK     = "Left click: use",
    RIGHT_CLICK    = "Right click: add/remove favorite",
    LEARNED        = "Destination learned in game",
    LEARNED_MSG    = "Learned: %s takes you to %s.",
    COMBAT         = "Not available in combat.",
    NONE           = "You don't have any teleports yet.",
    NO_MATCH       = "Nothing matches your search.",
    MORE           = "+%d more (type /zoneports)",
    MAP_TITLE      = "Teleports here",
    MAP_MINIMIZE   = "Click to minimize",
    MAP_EXPAND     = "Click to expand",
    MAP_DRAG       = "Drag: move",
    MAP_RESET      = "Right click: back to the corner",
    LOADED         = "Loaded. Type |cffffff00/zoneports|r to open.",
    -- options
    OPTIONS        = "Options",
    OPT_PORTALS    = "Show mage portals (for groups)",
    OPT_BANK       = "Show items that are in the bank (greyed out)",
    OPT_RANDOM     = "Random hearthstone button",
    OPT_RESTORE    = "Re-equip previous gear after teleporting",
    OPT_LEARN      = "Learn destinations when you teleport",
    OPT_MAP        = "Show teleports panel on the world map",
    OPT_MINIMAP    = "Show minimap button",
    OPT_FORGET     = "Forget learned destinations",
    FORGOTTEN      = "Learned destinations cleared.",
    -- check command
    CHECK_HEADER   = "Data check:",
    CHECK_BADMAP   = "  invalid map %s for %s",
    CHECK_LEARNED  = "  %s: data says %s, learned %s",
    CHECK_AUTO     = "  auto-detected (not in Data.lua): %s (%s)",
    CHECK_OK       = "  everything looks fine.",
    HELP           = "Commands: /zoneports [config | check | restore]",
    MINIMAP_TIP    = "Left click: open/close\nRight click: options\nDrag: move",
    BINDING_TOGGLE = "Open/close ZonePorts",
}

local locale = GetLocale()
if locale == "esES" or locale == "esMX" then
    L.SEARCH        = "Buscar zona o nombre"
    L.YOU_ARE_IN    = "Estás en: %s"
    L.FAVORITES     = "Favoritos"
    L.HOME          = "Hogar: %s"
    L.HOME_UNKNOWN  = "Hogar"
    L.COSMETIC      = "Piedras de hogar decorativas"
    L.RANDOM_HEARTH = "Piedra de hogar aleatoria"
    L.ANYWHERE      = "Destino variable"
    L.UNKNOWN       = "Destino por descubrir"
    L.UNKNOWN_TIP   = "Úsalo una vez y ZonePorts aprenderá a dónde te lleva."
    L.OTHER         = "Otros"
    L.RANDOM_SPOT   = "lugar aleatorio"
    L.PORTAL        = "portal"
    L.IN_BANK       = "en el banco"
    L.EQUIP_FIRST   = "Haz clic para equiparlo, espera la recarga y vuelve a hacer clic."
    L.EQUIPPING     = "Equipando %s. Vuelve a hacer clic cuando acabe la recarga."
    L.RESTORED      = "Equipo restaurado."
    L.LEFT_CLICK    = "Clic izquierdo: usar"
    L.RIGHT_CLICK   = "Clic derecho: añadir/quitar de favoritos"
    L.LEARNED       = "Destino aprendido en el juego"
    L.LEARNED_MSG   = "Aprendido: %s te lleva a %s."
    L.COMBAT        = "No disponible en combate."
    L.NONE          = "Todavía no tienes teletransportes."
    L.NO_MATCH      = "Nada coincide con la búsqueda."
    L.MORE          = "+%d más (escribe /zoneports)"
    L.MAP_TITLE     = "Teletransportes aquí"
    L.MAP_MINIMIZE  = "Clic para minimizar"
    L.MAP_EXPAND    = "Clic para desplegar"
    L.MAP_DRAG      = "Arrastrar: mover"
    L.MAP_RESET     = "Clic derecho: volver a la esquina"
    L.LOADED        = "Cargado. Escribe |cffffff00/zoneports|r para abrirlo."
    L.OPTIONS       = "Opciones"
    L.OPT_PORTALS   = "Mostrar portales de mago (para grupos)"
    L.OPT_BANK      = "Mostrar objetos que están en el banco (en gris)"
    L.OPT_RANDOM    = "Botón de piedra de hogar aleatoria"
    L.OPT_RESTORE   = "Volver a equipar el equipo anterior tras teletransportarte"
    L.OPT_LEARN     = "Aprender destinos al teletransportarte"
    L.OPT_MAP       = "Mostrar panel de teletransportes en el mapa del mundo"
    L.OPT_MINIMAP   = "Mostrar botón en el minimapa"
    L.OPT_FORGET    = "Olvidar destinos aprendidos"
    L.FORGOTTEN     = "Destinos aprendidos borrados."
    L.CHECK_HEADER  = "Revisión de datos:"
    L.CHECK_BADMAP  = "  mapa %s no válido para %s"
    L.CHECK_LEARNED = "  %s: los datos dicen %s, aprendido %s"
    L.CHECK_AUTO    = "  detectado automáticamente (no está en Data.lua): %s (%s)"
    L.CHECK_OK      = "  todo parece correcto."
    L.HELP          = "Comandos: /zoneports [config | check | restore]"
    L.MINIMAP_TIP   = "Clic izquierdo: abrir/cerrar\nClic derecho: opciones\nArrastrar: mover"
    L.BINDING_TOGGLE = "Abrir/cerrar ZonePorts"
end

ns.L = L

BINDING_HEADER_ZONEPORTS = "ZonePorts"
BINDING_NAME_ZONEPORTS_TOGGLE = L.BINDING_TOGGLE
