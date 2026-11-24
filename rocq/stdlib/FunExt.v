Require Import Eq.
Require Import HOL.
Require Import mappings.
Axiom funExt : forall v1573 : Type', forall v1574 : Type', forall v1575 : v1573 -> v1574, forall v1576 : v1573 -> v1574, (forall v1578 : v1573, (v1575 v1578) = (v1576 v1578)) -> v1575 = v1576.
