#define OVERMAP_STATION_TURN_RATE (3 / (1 SECONDS))

#define OVERMAP_ENGINE_OVERDRIVE_THRUST 1.5
#define OVERMAP_ENGINE_HEAT_MAX 100
#define OVERMAP_ENGINE_HEAT_RATE 8
#define OVERMAP_ENGINE_COOL_RATE 4
#define OVERMAP_ENGINE_HEAT_RESTART 30
#define OVERMAP_ENGINE_FAULT_BATCH (1 SECONDS)
#define OVERMAP_BOW_CACHE_TIME (5 SECONDS)
#define OVERMAP_STATION_ZONE_MARGIN 48
#define OVERMAP_FORWARD_FIRE_CELLS 3
#define OVERMAP_RAILGUN_SHRAPNEL_COUNT 12
#define OVERMAP_RAM_DAMAGE_SPEED 50
#define OVERMAP_CUSTOM_SHUTTLE_MAX_TILES 400
#define OVERMAP_ENGINE_OVERHEAT_DAMAGE 0.15
#define OVERMAP_ENGINE_EXHAUST_INTERVAL (1 SECONDS)
#define OVERMAP_ENGINE_EXHAUST_BURN 6
#define OVERMAP_JOLT_RUMBLE_SOUND 'sound/ambience/earth_rumble/earth_rumble_distant1.ogg'

#define OVERMAP_PRECISION_SCALE 0.25
/// Сколько действует положение экранного штурвала без подтверждения от пульта.
#define OVERMAP_YOKE_TIMEOUT (1 SECONDS)
// Калибровка штурвала: свободный ход и наименьшая сила управления.
#define OVERMAP_YOKE_DEAD_ZONE 0.1
#define OVERMAP_YOKE_DEAD_ZONE_MAX 0.5
#define OVERMAP_YOKE_SCALE_MIN 0.2
#define OVERMAP_HOLD_PROGRADE "prograde"
#define OVERMAP_HOLD_RETROGRADE "retrograde"
#define OVERMAP_HOLD_CURRENT "current"

#define OVERMAP_SHIELD_CAPACITY 600
#define OVERMAP_SHIELD_REGEN 12
#define OVERMAP_SHIELD_REGEN_DELAY (6 SECONDS)
#define OVERMAP_SHIELD_DECAY 0.25
#define OVERMAP_SHIELD_CACHE_TIME (2 SECONDS)
#define OVERMAP_SHIELD_CORONA_COST 25
#define OVERMAP_SHIELD_CORE_COST 400
#define OVERMAP_SHIELD_ION_DRAIN 40

#define OVERMAP_PD_RANGE 40
#define OVERMAP_PD_CHANCE 60
#define OVERMAP_PD_AMMO 3

#define OVERMAP_FIRE_SOLUTION_PASSES 2
#define OVERMAP_LOADER_CAPACITY 300
#define OVERMAP_LOADER_FEED 10

#define OVERMAP_STATION_JUMP_PREP (10 MINUTES)
#define OVERMAP_SHIELD_PIERCE_KEEP 0.75

#define OVERMAP_NOTICE_WARN "warn"
#define OVERMAP_NOTICE_DANGER "danger"
#define OVERMAP_NOTICE_FROM_SENSORS "СЕНСОРЫ"
#define OVERMAP_NOTICE_FROM_ENGINES "ДВИГАТЕЛИ"

// Роли автоматической обороны корабельных орудий.
#define SHIP_PD_GUN "gun"
#define SHIP_PD_ENERGY "energy"
#define SHIP_PD_MISSILE "missile"
#define SHIP_PD_CRAFT "craft"

/// Неконтактный взрыватель перехватчиков и ракет по приманкам, мировых единиц.
#define OVERMAP_PROXIMITY_FUSE 6
/// С какого расстояния голографическая приманка уводит ракету.
#define OVERMAP_DECOY_LURE_RANGE 160
/// Дальность поиска новой цели умной ракетой.
#define OVERMAP_SMART_SEEK_RANGE 900
/// Гравитационный отражатель: запас над корпусом и сила поворота (град/с у борта).
#define OVERMAP_DEFLECT_RANGE 60
#define OVERMAP_DEFLECT_RATE 140
/// Дроны-перехватчики: запас над корпусом и шанс сбить снаряд.
#define OVERMAP_DRONE_RANGE 50
#define OVERMAP_DRONE_KILL_CHANCE 70
/// Корпус радиусом больше этого принимает импульс пропорционально слабее.
#define OVERMAP_IMPULSE_MASS_RADIUS 8
/// Генератор защитного поля: прибавка к ёмкости и восстановлению щита и предел.
#define OVERMAP_FIELD_BOOST 0.5
#define OVERMAP_FIELD_BOOST_MAX 2
/// ЭМИ-генератор: радиус над корпусом и удар по чужим щитам.
#define OVERMAP_EMP_BURST_RANGE 90
#define OVERMAP_EMP_BURST_SHIELD 400
/// Голографическая приманка: дальность выброса и время жизни.
#define OVERMAP_DECOY_MAX_RANGE 400
#define OVERMAP_DECOY_LIFETIME (60 SECONDS)
/// Малый корабль для оборонительной турели: под, шаттл с корпусом не больше этого радиуса.
#define OVERMAP_SMALL_CRAFT_RADIUS 9
