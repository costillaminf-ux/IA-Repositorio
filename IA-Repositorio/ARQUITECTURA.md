# AETHERBOUND - Arquitectura Completa

## MMORPG HD-2D (Godot 4.3+ / Vulkan / GDScript)

**Total: 97 scripts + 14 escenas + 5 shaders + 3 recursos = 114 archivos**

---

## 📁 1. NÚCLEO (Core)

### `project.godot`
Configuración principal del proyecto Godot 4.3+:
- Renderer: Vulkan (multithreaded)
- Resolución: 1920x1080 fullscreen
- VSync, HIDPI, sombras 4096
- Efectos: glow, volumetric fog, SSAO, SSIL
- **Autoloads**: Globals, GameManager, InputHandler, MultiplayerManager

### `scripts/core/globals.gd` — Autoload
Constantes y fórmulas globales del juego:
- **Enums**: Element (8), DamageType (3), WeaponType (10), ArmorType (4), Rarity (6), EntityState (8), Profession (8), Weather (6), Faction (6), RegionType (10)
- **Constantes**: MAX_LEVEL=999, MAX_PLAYERS=64, TICK_RATE=20, fórmulas de EXP, daño, atributos
- **Funciones helper**: `exp_for_level()`, `attribute_bonus()`, `damage_after_defense()`

### `scripts/core/game_manager.gd` — Autoload
Máquina de estados del juego:
- Estados: MENU → LOADING → PLAYING → PAUSED → CUTSCENE
- Save/Load en 3 slots (user://save_*.dat)
- Serialización de player (atributos, skills, inventario, profesiones, posición)

### `scripts/core/entity_manager.gd`
Sistema ECS-inspired:
- Registro de entidades con ID único
- Component pools por tipo
- Búsqueda por componente y por rango (3D)
- Sistema de registro de systems

### `scripts/core/input_handler.gd` — Autoload
Mapeo de input a acciones del jugador:
- WASD + Sprint + Attack/Dodge/Block
- 8 skill slots (teclas 1-8)
- Cámara: Q/E rotar, scroll zoom
- UI: I inventario, P skill tree, Esc menú, F interactuar

### `scripts/core/attribute_system.gd`
Sistema de atributos (autoload en player):
- **7 atributos**: Strength, Dexterity, Vitality, Intelligence, Spirit, Wisdom, Luck
- Nivelación con fórmula de EXP
- Masteries por acción (Skyrim + Albion style)
- Stats derivados: HP, MP, attack, defense, dodge, crit, ASPD, CSPD

---

## 📁 2. CÁMARA

### `scripts/camera/orthographic_camera.gd`
Cámara HD-2D cinematográfica:
- Proyección ortogonal con tilt angle
- Follow suave (lerp) al target
- Rotación de 90° (Q/E)
- Zoom con scroll wheel (4-25)
- Shake con decaimiento
- Offset vertical para ángulo isométrico

---

## 📁 3. ENTIDADES

### `scripts/entity/player_entity.gd`
Player: CharacterBody3D:
- Movimiento WASD con sprint
- Dodge con i-frames
- Rotación suave (slerp)
- Sistema de combos (window 0.6s)
- Integración con AttributeSystem, CombatSystem, WeaponSystem, SkillTree
- Interacción con raycast

### `scripts/entity/enemy_entity.gd`
Base class enemigo:
- Stats: health, damage, speed, detection/aggro range, element, rarity
- Rareza escala stats (COMMON 1x → MYTHIC 4.5x)
- Integración con AttributeSystem, CombatSystem, AIController, LootTable
- Pathfinding con NavigationAgent3D
- Daño elemental: fire (1.2x), ice (slow), lightning (chain), poison (DoT), holy (2x vs undead)

### Types específicos:
| Tipo | Archivo | Mecánica única |
|------|---------|----------------|
| Slime | `slime_enemy.gd` | Salto, split al morir (50% HP, 50% DMG) |
| Goblin | `goblin_enemy.gd` | Chain attacks, flee when hurt |
| Archer | `archer_enemy.gd` | Mantiene distancia, aim delay, strafe |
| Wizard | `wizard_enemy.gd` | Cast time, AoE, single target spells |
| Elite | `elite_enemy.gd` | 4 subtipos: brute/assassin/commander/berserker, enrage |
| Boss | `boss_enemy.gd` | 3 tipos: dragon/lich/golem, fases (transitions), summon minions |

### `scripts/entity/mount_entity.gd`
Montura:
- 3 tipos: ground, flying, aquatic
- Sprint con stamina, boost especial
- Montar/desmontar con reposicionamiento
- Física integrada con cámara

### `scripts/entities/projectile.gd`
Proyectil base:
- Movimiento direccional, lifetime
- Damage elemental, piercing, explosión con AoE falloff
- Colisión con Area3D, evita owner

---

## 📁 4. COMBATE

### `scripts/combat/combat_system.gd`
Sistema de combate:
- HP/MP con señales de cambio
- Fórmula de daño: `raw * (1 - defense/(defense+500))`
- Block: 60% reduction
- Dodge: invulnerabilidad + cooldown 0.8s
- Status effects: poison, burn, slow, stun
- Modifiers: damage multipliers dinámicos
- Estados: IDLE, MOVING, ATTACKING, CASTING, BLOCKING, DODGING, STUNNED, DEAD

### `scripts/combat/weapon_system.gd`
Sistema de armas:
- 10 tipos, 6 rarezas, 8 tiers
- Stats: damage, attack_speed, range, crit_chance, crit_damage, penetration
- Evolución visual por upgrade:
  - +1: Glow effect (OmniLight3D)
  - +3: Particle effects (GPUParticles3D)
  - +5: Rune effects
  - +7: Trail effects
- Rareza escala stats: COMMON 1x → MYTHIC 4.5x
- Save/Load completo

### `scripts/combat/boss_telegraph.gd`
Telegraph de ataques:
- 5 formas: line, circle, cone, cross, ring
- Pulso de advertencia, fade out
- Warning time configurable
- Factory method estático

### `scripts/skills/skill_tree.gd`
Árbol de habilidades:
- 12+ skills (Power Strike, Whirlwind, Heal, Fireball, Ice Barrier, Summon Spirit, Berserk, etc.)
- Requisitos entre skills (skill tree)
- Active/passive skills
- Modifiers por nivel
- Save/Load

---

## 📁 5. MUNDO

### `scripts/world/day_night_cycle.gd`
Ciclo día/noche:
- Duración configurable (20 min default)
- Sol/luna con interpolación de ángulo
- Color de luz dinámico (blanco → naranja)
- Ambient light (0.1 → 0.6)
- Niebla volumétrica con cambio de color/densidad
- Señales: time_changed, day_started, night_started

### `scripts/world/weather_system.gd`
Sistema climático:
- 6 estados: CLEAR, CLOUDY, RAIN, STORM, SNOW, FOG
- Transiciones suaves (5s fade)
- Partículas: lluvia (5000), nieve (3000)
- Densidad de niebla por clima

### `scripts/world/region_manager.gd`
Gestión de regiones:
- 9 regiones: Everbright Fields, Verdant Forest, Scorched Desert, Frostpeak Mountains, Murkmire Swamp, Ashlands, Sunken Shores, Ironhart Town, Frozen Tundra
- AABB bounds por región
- Difficulty level por región (1-50)
- Ambient color por región
- Señal: region_changed

### `scripts/world/world_generator.gd`
Generación procedural de mundo:
- Perlin noise para altura (FBM, 4 octavas)
- Perlin noise para biomas
- Chunks de 64x64 con view distance
- Limpieza de chunks distantes

### `scripts/world/npc_system.gd`
Sistema de NPCs:
- Diálogos con árbol de opciones
- Compra/venta (merchant)
- Quests (quest giver)
- Entrenamiento (trainer)
- Sistema de áreas de interacción

### `scripts/world/enemy_spawner.gd`
Spawner de enemigos:
- Spawn por oleadas con intervalo
- Variantes con peso por nivel
- Raycast para posicionamiento en terreno
- Limpieza automática

### `scripts/world/mini_boss_spawner.gd`
Mini-jefes por región:
- 8 tipos: forest_titan, ancient_ent, sand_wyrm, frost_giant, swamp_king, fire_elemental, sea_serpent, ice_queen
- Respawn timer (5 min)
- Loot exclusivo por región
- Drops visuales con color por rareza

---

## 📁 6. DUNGEONS

### `scripts/world/dungeon_generator.gd`
Generación procedural de mazmorras:
- Grid 50x50 con 10+ salas (BSP)
- 10 tile types: WALL, FLOOR, CORRIDOR, DOOR, CHEST, SPAWNER, TRAP, ENTRANCE, EXIT, BOSS_ROOM
- Conexión Delaunay-like con corredores
- Dead end cleanup
- Colocación de boss room (más lejana de entrada)

### `scripts/world/dungeon_manager.gd`
Gestión de mazmorras:
- Creación/entrada/salida de instancias
- Máximo 10 instancias simultáneas
- Señales: entered, cleared, boss_defeated, treasure_claimed

### `scripts/world/dungeon_instance.gd`
Instancia de mazmorra:
- Estado: active, cleared, abandoned
- Seguimiento de jugadores, enemigos
- Portal de salida al limpiar

### `scripts/world/dungeon_room.gd`
Salas de mazmorra:
- 5 temáticas: ruins, ice, volcanic, crystal, abyssal
- Spawn de enemigos por tipo de sala
- Sellado de puertas al entrar en combate
- Cofre de recompensa al limpiar

### `scripts/world/dungeon_door.gd`
Puertas:
- 4 tipos: normal, boss, key, puzzle
- Interpolación de apertura/cierre
- Auto-close configurable
- Sistema de llaves (required_key + inventario)

### `scripts/world/dungeon_traps.gd`
Trampas:
- 6 tipos: arrow, spike, fire, ice, lightning, poison
- Advertencia visual con pulso
- Damage elemental y AoE
- Cooldown entre activaciones
- Efectos visuales por elemento

---

## 📁 7. ITEMS Y ECONOMÍA

### `scripts/items/inventory_system.gd`
Inventario:
- 64 slots + 10 equipment slots
- Stackable items (max 99)
- Equip/unequip por slot
- Sistema de stats por equipamiento
- Gold management
- Save/Load completo

### `scripts/items/loot_table.gd`
Loot:
- Items con probabilidad, cantidad (min/max)
- Modificador por rareza del enemigo
- Gold drops
- Quality range para crafting
- Save/Load

### `scripts/items/advanced_crafting.gd`
Crafting avanzado:
- 8 calidades: Crude → Mythic (0.5x → 5.0x stats)
- Calidad basada en: level del crafter, profession level, calidad de ingredientes
- Degradación por uso (chance por rarity)
- Sistema de reparación
- 8 encantamientos con probabilidad de éxito/fallo/destrucción

### `scripts/economy/trade_system.gd`
Trading entre jugadores:
- Solicitud por nombre, ofrecer items/oro
- Sincronización RPC, ejecución server-side

### `scripts/economy/auction_house.gd`
Auction House:
- Compra directa + subastas con pujas
- 7 categorías, búsqueda por filtros
- Listing fee 5%, límite 10/jugador
- Auto-expirado (24h) con devolución/venta

### `scripts/professions/profession_system.gd`
8 profesiones: Mining, Woodcutting, Farming, Alchemy, Blacksmithing, Tailoring, Enchanting, Cooking
- Recipes desbloqueables por nivel
- EXP por profesión
- Save/Load

---

## 📁 8. QUESTS Y NARRATIVA

### `scripts/quests/quest.gd`
Recurso Quest:
- 8 tipos de objetivos: kill, gather, delivery, escort, exploration, boss, dungeon, crafting
- Requisitos: nivel, prerrequisitos, items, facción
- Quest chains (next_quest_id)
- Repeatable con cooldown
- Auto-complete opcional
- Serialización

### `scripts/quests/quest_manager.gd`
Gestión de quests:
- 14 quests predefinidas con cadenas
- Ciclo: locked → available → active → completed → turned_in
- Objectives tracking con progreso
- Recompensas: EXP, gold, items, reputación
- Notificaciones de progreso
- Save/Load

### `scripts/quests/quest_objective.gd`
Tracking individual de objetivos:
- Progress por objetivo
- Auto-detección de completitud
- Señales por objetivo

### `scripts/world/dialogue_system.gd`
Diálogos branching:
- Nodos con opciones, condiciones y acciones
- Condiciones: nivel, quest, items, facción
- Acciones: accept_quest, give_item, add_gold, add_exp, teleport, open_shop
- Historial de navegación

### `scripts/world/lore_system.gd`
Lore:
- 28 entries en 5 categorías: region, faction, bestiary, item, history
- Sistema de descubrimiento con tags
- Prerrequisitos entre entries
- Save/Load

---

## 📁 9. MULTIPLAYER

### `scripts/multiplayer/multiplayer_manager.gd` — Autoload
Server/client ENet:
- Puerto 34567, 64 jugadores
- Server authority
- Spawn/replicación de jugadores
- RPCs de sincronización

### `scripts/multiplayer/sync_manager.gd`
Sincronización:
- Server-authoritative tick rate (20Hz)
- Interpolación cliente con history buffer
- Delta encoding (solo cambios)
- Input prediction
- Full state cada 20 ticks

### `scripts/multiplayer/lobby_manager.gd`
Lobby:
- Crear/hostear servidor, join por IP
- LAN discovery UDP
- Lista de jugadores con kick/invite
- Verificación de versión

### `scripts/multiplayer/chat_system.gd`
Chat:
- 7 canales: general, party, whisper, global, system, combat, trade
- Comandos: /w, /p, /g, /invite, /leave, /duel, /help
- Whisper privado, historial 100 msgs

### `scripts/multiplayer/party_manager.gd`
Party:
- Crear/invitar/kick/leave/disband
- Liderazgo automático
- Sincronización de stats entre miembros
- Compartición de EXP

### `scripts/multiplayer/pvp_manager.gd`
PvP:
- Estados: PEACE, DUELING, FACTION_WAR, OPEN_PVP
- Duelos 1v1 con solicitud/countdown
- Zonas: arena (always), wilderness (consent), safe (never)

### `scripts/multiplayer/dungeon_instancing.gd`
Instancias de mazmorra en red:
- RPCs para crear/unirse/salir/cerrar
- Timeout de 30 min
- Sincronización de boss y enemigos

### `scripts/multiplayer/anti_cheat.gd`
Anti-cheat:
- Validaciones: speed, teleport, attack speed, damage, heal, stat, level
- Sistema de violaciones con auto-ban
- Ban list persistente (24h, user://bans.dat)

---

## 📁 10. UI

### Menú Principal
| Archivo | Función |
|---------|---------|
| `main_menu.gd` | Menú con press-any-key, new/load/settings/credits/quit |
| `main_menu.tscn` | Escena con paneles |

### Creación de Personaje
| Archivo | Función |
|---------|---------|
| `character_creation.gd` | 7 atributos, 70 puntos, randomize |
| `character_creation.tscn` | Escena con spinboxes |

### HUD
| Archivo | Función |
|---------|---------|
| `hud.gd` | HP/MP/EXP bars, level, gold, time, region, combos, damage numbers |
| `hud.tscn` | Escena HUD |
| `minimap.gd` | Minimapa renderizado en tiempo real con marcadores |
| `hotbar.gd` | 8 slots para skills, drag & drop, atajos 1-8 |
| `buff_indicator.gd` | Buffs/debuffs con duración y stacks |
| `notification_system.gd` | Toast notifications con colas y tipos |

### Menús
| Archivo | Función |
|---------|---------|
| `character_sheet.gd` | Stats detallados, masteries, paperdoll, gastar puntos |
| `inventory_ui.gd` | Grid 64 slots, equipamiento, descripción |
| `skill_tree_ui.gd` | Árbol de habilidades visual |
| `crafting_ui.gd` | Profesiones, recetas, craft |
| `quest_log.gd` | Log con tabs (active/completed/available) |
| `quest_tracker.gd` | Tracker en HUD (hasta 5) |
| `lore_book.gd` | Lore con búsqueda, filtros, progreso |
| `settings_menu.gd` | Video, audio, controles (persistente) |
| `loading_screen.gd` | Pantalla de carga asíncrona con tips |

---

## 📁 11. ASSETS

### `scripts/assets/asset_generator.gd`
Generador procedural de:
- Sprites de personajes (32x48, animaciones completas)
- Sprites de armas (por tipo/rareza/tier)
- Iconos UI (círculo, cuadrado, diamante, hex)
- Texturas de partículas
- Normal maps desde altura
- Texturas de tiles

### `scripts/assets/asset_manager.gd`
Cache y pre-generación:
- Texturas, materiales, escenas cacheados
- Generación automática al iniciar
- Métodos de acceso a assets
- Guardado a disco (art/generated/)

### `scripts/assets/sprite_sheet.gd`
Sprite sheets:
- Definiciones de animaciones
- AtlasTexture por frame
- Factory para player sheet

---

## 📁 12. AUDIO

### `scripts/audio/audio_manager.gd`
Gestor central:
- 5 buses: Master, Music, SFX, Ambient, Voice
- Control de volumen por bus
- Helpers: play_footstep(), play_impact(), play_ui_sfx()

### `scripts/audio/music_manager.gd`
Música:
- 14 pistas procedurales (menú, 8 regiones, combate, boss, dungeon)
- Crossfade entre pistas
- Transición combate/exploración automática

### `scripts/audio/sfx_manager.gd`
Efectos de sonido:
- 50+ SFX procedurales (UI, footsteps, armas, magia, combate, enemigos, interactivos)
- Pool de 16 players 2D + 32 players 3D

### `scripts/audio/ambient_system.gd`
Ambiente:
- 15 ambientes procedurales por región/clima
- Fade in/out automático

### `scripts/audio/audio_emitter_3d.gd`
Emisor 3D:
- Trigger por área, pitch aleatorio, offset
- Factory method

### `scripts/audio/procedural_audio.gd`
Síntesis procedural:
- 5 tipos: beep, sweep, noise, tone, ambient
- Envelope ADSR, modulación, harmonics

---

## 📁 13. ENDGAME & PROGRESIÓN

### `scripts/core/endgame_progression.gd`
- **Prestige**: 8 títulos (Novice → Transcendent), stats bonus
- **Rebirth**: Reinicio con bonos permanentes (stat_points, exp_mult, gold_mult)
- **8 Reliquias**: Phoenix Feather, Dragon Scale, Void Crystal, Titan Heart, Timeless Sand, Lunar Tear, Abyssal Core, Guardian Stone
- **3 Armor Sets**: Lightbringer's Valor, Shadowstalker's Guile, Arcanist's Wisdom

### `scripts/core/achievement_system.gd`
34 achievements en 6 categorías (combat, exploration, crafting, quest, social, endgame)

### `scripts/core/season_pass.gd`
100 tiers (50 free + 50 premium), Season of Origins (90 días)

---

## 📁 14. SHADERS

| Shader | Función |
|--------|---------|
| `hd2d_post_process.gdshader` | Bloom, glow, pixel snap, vignette |
| `volumetric_fog.gdshader` | Niebla volumétrica con noise 3D FBM |
| `weapon_glow.gdshader` | Brillo pulsante para armas |
| `pixel_art_sprite.gdshader` | Sprites pixelart con normal maps |
| `particle_additive.gdshader` | Partículas emisivas (blend add) |

---

## 📁 15. CONFIGURACIÓN Y PULIDO

| Archivo | Función |
|---------|---------|
| `performance_manager.gd` | LOD, dynamic resolution, shadow quality, stats |
| `network_optimizer.gd` | Compresión GZIP, delta encoding, interest management |
| `error_handler.gd` | Logging a archivo, crash reports |
| `test_suite.gd` | 30+ tests en 6 categorías |
| `build_config.gd` | Export presets, dedicated server, auto-update |
| `loading_screen.gd` | Carga asíncrona con threaded loader + 20 tips |

---

## 📊 ESTADÍSTICAS FINALES

| Métrica | Valor |
|---------|-------|
| **Total archivos** | 114 |
| **Scripts GDScript** | 97 |
| **Escenas .tscn** | 14 |
| **Shaders .gdshader** | 5 |
| **Recursos .tres** | 3 |
| **Fases implementadas** | 10/10 (100%) |

### Cobertura de sistemas:
- ✅ Motor gráfico HD-2D (Vulkan + shaders)
- ✅ Cámara cinematográfica
- ✅ Combate action con 6 estados
- ✅ 7 atributos + masteries por acción
- ✅ 6 tipos de enemigos con IA state machine
- ✅ 9 regiones interconectadas
- ✅ Dungeons procedurales con salas/trampas/jefes
- ✅ 14 quests con cadenas y branching
- ✅ 5 facciones con 6 rangos cada una
- ✅ 8 profesiones con recipes
- ✅ Sistema de armas con evolución visual
- ✅ Skill tree con 12+ habilidades
- ✅ Multiplayer ENet (64 players)
- ✅ Intercambio + Auction House
- ✅ Crafting con calidad y encantado
- ✅ Endgame: prestige, rebirth, reliquias, armor sets
- ✅ 34 logros + Season Pass (100 tiers)
- ✅ Audio procedural (música, SFX, ambiente 3D)
- ✅ Anti-cheat, logging, tests, builds
- ✅ Save/Load de todos los sistemas
