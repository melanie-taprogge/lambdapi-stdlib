Require Import mappings.
Definition lp_u2218 : forall v177 : Type', forall v178 : Type', forall v179 : Type', (v178 -> v179) -> (v177 -> v178) -> v177 -> v179 := fun v183 : Type' => fun v184 : Type' => fun v185 : Type' => fun v186 : v184 -> v185 => fun v187 : v183 -> v184 => fun v188 : v183 => v186 (v187 v188).
