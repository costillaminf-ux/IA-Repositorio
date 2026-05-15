class_name EntityManager
extends Node

var entities := {}
var entity_counter := 0
var systems := {}
var component_pools := {}

signal entity_registered(entity_id: int, entity: Node)
signal entity_unregistered(entity_id: int)

func register_entity(entity: Node) -> int:
	entity_counter += 1
	var eid = entity_counter
	entities[eid] = entity
	entity.set_meta("entity_id", eid)
	entity_registered.emit(eid, entity)
	return eid

func unregister_entity(eid: int) -> void:
	if eid in entities:
		entities[eid].set_meta("entity_id", null)
		entities.erase(eid)
		entity_unregistered.emit(eid)

func get_entity(eid: int) -> Node:
	return entities.get(eid)

func get_entities_with_component(component_name: String) -> Array:
	var result := []
	for eid in entities:
		var ent = entities[eid]
		if ent.has_node(component_name):
			result.append(ent)
	return result

func get_entities_in_range(origin: Vector3, radius: float) -> Array:
	var result := []
	var r2 = radius * radius
	for eid in entities:
		var ent = entities[eid]
		if ent is Node3D and ent.global_position.distance_squared_to(origin) <= r2:
			result.append(ent)
	return result

func register_system(name: String, system: Node) -> void:
	systems[name] = system
	add_child(system)

func get_system(name: String) -> Node:
	return systems.get(name)

func add_component(entity: Node, component: Node) -> void:
	entity.add_child(component)
	var cname = component.get_class()
	if not component_pools.has(cname):
		component_pools[cname] = []
	component_pools[cname].append(component)

func remove_component(entity: Node, component_name: String) -> void:
	var comp = entity.get_node_or_null(component_name)
	if comp:
		entity.remove_child(comp)
		comp.queue_free()

func clear_all() -> void:
	entities.clear()
	entity_counter = 0
	systems.clear()
	component_pools.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
