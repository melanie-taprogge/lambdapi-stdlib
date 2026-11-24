Require Import mappings.
Axiom option : Type' -> Type'.
Axiom none : forall v25 : Type', option v25.
Axiom some : forall v26 : Type', v26 -> option v26.
