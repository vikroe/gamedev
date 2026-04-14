extends Node

var faction_relationship: Dictionary[Globals.Faction, Globals.FactionRelationship] = {
  Globals.Faction.PLAYERS: Globals.FactionRelationship.ALLY,
  Globals.Faction.GUARDS: Globals.FactionRelationship.ENEMY,
  Globals.Faction.TRADER: Globals.FactionRelationship.NEUTRAL,
}
