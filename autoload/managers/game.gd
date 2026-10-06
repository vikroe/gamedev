class_name Game extends Object

static var faction_relationship: Dictionary[Globals.Faction, Globals.FactionRelationship] = {
  Globals.Faction.PLAYERS: Globals.FactionRelationship.ALLY,
  Globals.Faction.GUARDS: Globals.FactionRelationship.ENEMY,
  Globals.Faction.TRADER: Globals.FactionRelationship.NEUTRAL,
}


static func relationship_with(faction: Globals.Faction):
  return faction_relationship.get(faction)
