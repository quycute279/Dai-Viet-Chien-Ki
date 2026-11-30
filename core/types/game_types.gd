class_name GameTypes
extends RefCounted
## Shared numeric IDs. Append values; do not reorder serialized enums.

enum TeamID { NONE = -1, TEAM_A = 0, TEAM_B = 1 }
enum UnitType { INFANTRY, CAVALRY, ELEPHANT, ARCHER, SUPPLY }
enum TerrainType { PLAINS, FOREST, HIGHLANDS }
enum ResourceType { FOOD, MATERIEL }
enum BuildingType { CAPITAL, CAMP }
enum MatchState { PREPARATION, PLAYING, PAUSED, FINISHED }
enum CommandType { MOVE, ATTACK, HOLD, RETREAT, CAPTURE, RESUPPLY, STOP }
enum MatchEndReason { NONE, KING_KILLED, KING_CAPTURED, ALL_ORIGINAL_CAMPS_LOST, POPULATION_DEPLETED }


static func is_faction(team: TeamID) -> bool:
	return team == TeamID.TEAM_A or team == TeamID.TEAM_B
