extends Node
## Every number that changes how the game feels. Change one, press F5, feel it.

@export_group("Robot")
@export var hop_time := 0.10 ## Seconds one hop takes. Smaller = faster robot.
@export var hearts := 3 ## Hits you can take before you lose.
@export var safe_time := 1.2 ## Seconds you cannot be hit after a hit.
@export var robot_size := 2.0 ## How big the robot is drawn. 1 = one tile.

@export_group("Boss (one number per phase)")
@export var zaps_needed: Array[int] = [6, 7, 8, 9] ## Sparks to finish each phase.
@export var warn_time: Array[float] = [0.80, 0.68, 0.58, 0.50] ## Seconds of amber warning. Smaller = harder.
@export var rest_time: Array[float] = [0.80, 0.55, 0.35, 0.20] ## Seconds between attacks. Smaller = harder.
@export var cube_speed: Array[float] = [7.0, 8.5, 10.0, 11.5] ## Sugar cube speed in tiles per second.
@export var hit_time := 0.16 ## Seconds a red tile can hurt you.

@export_group("Sparks")
@export var spark_delay := 0.45 ## Seconds before the next spark appears.
@export var spark_distance := 5 ## A new spark is at least this many hops away.

@export_group("Feel")
@export var shake := 1.0 ## Screen shake. 0 = off.
@export var music_db := -13.0 ## Music loudness. Lower = quieter.
@export var sfx_db := -5.0 ## Sound effect loudness.
