Require Import FOL.
Require Import mappings.
Definition εₑ : forall v1227 : Type', forall v1228 : v1227 -> Prop, (v1228 (@eps v1227 v1228)) -> ex_ v1227 (fun v1231 : v1227 => v1228 v1231) := fun v1232 : Type' => fun v1233 : v1232 -> Prop => fun v1235 : v1233 (@eps v1232 v1233) => @ex_intro v1232 (fun v1236 : v1232 => v1233 v1236) (@eps v1232 v1233) v1235.
