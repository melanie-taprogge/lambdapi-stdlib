Require Import Bool.
Require Import Eq.
Require Import FOL.
Require Import mappings.
Definition lp_Lt_u2260_Eq : @neq comparison_type Lt Eq := fun v5855 : Lt = Eq => @ind_eq comparison_type Lt Eq v5855 (fun v5856 : comparison_type => istrue (lp_isEq v5856)) I.
Definition lp_Gt_u2260_Eq : @neq comparison_type Gt Eq := fun v5857 : Gt = Eq => @ind_eq comparison_type Gt Eq v5857 (fun v5858 : comparison_type => istrue (lp_isEq v5858)) I.
Definition lp_Gt_u2260_Lt : @neq comparison_type Gt Lt := fun v5859 : Gt = Lt => @ind_eq comparison_type Gt Lt v5859 (fun v5860 : comparison_type => istrue (lp_isLt v5860)) I.
Definition opp_idem : forall v5862 : comparison_type, (lp_opp (lp_opp v5862)) = v5862 := @comparison_rect (fun v5863 : comparison => (lp_opp (lp_opp v5863)) = v5863) (@eq_refl comparison_type (lp_opp (lp_opp Eq))) (@eq_refl comparison_type (lp_opp (lp_opp Lt))) (@eq_refl comparison_type (lp_opp (lp_opp Gt))).
