# Spec Delta

## MODIFIED Requirements

### Requirement: Near-ties need confirmation, and the closest ties also need quantity agreement
Below .05 margin, acceptance SHALL require confirmation of the same ID at .55 or above. Below .03 it SHALL also require a title quantity of at least 10 equal to the raw name's last number, or a corroborated screenshot model digit as defined below. When a screenshot meets the added name after a repeated model rule below, these and the baseline gates SHALL apply to the complete base portion as the title. The full title's tie and confirming pick SHALL NOT decide that result.

#### Scenario: Confirmed near-tie
- **WHEN** the margin is .04 and the confirming matcher picked the best item with confidence .70
- **THEN** the best is accepted

#### Scenario: Close tie with quantity agreement
- **WHEN** the margin is .01, the confirming matcher agrees, and the title "5.56x45 (20 pcs)" has quantity 20, as does the best candidate's raw name
- **THEN** the best is accepted

#### Scenario: Close tie without quantity
- **WHEN** the margin is .01, the confirming matcher agrees, and the title has no number of 10 or more and no corroborated model digit
- **THEN** the result is `ambiguous`

#### Scenario: A screenshot supplies the missing evidence
- **WHEN** a screenshot meets the corroborated model digit rule below and the title quantity is 1
- **THEN** the exact winner is accepted with its original scores and margin

## ADDED Requirements

### Requirement: Corroborated model digit
An ambiguous screenshot title SHALL qualify only if the complete raw name matches exactly, both matchers score the same unique winner at 1, the margin is positive but below .03, and the intact title pixels confirm a single terminal 1 in the differing model code. Close competitors MUST differ only in that digit or by one following digit. Shared display names SHALL stay ambiguous.

#### Scenario: Model followed by a longer model in the catalog
- **WHEN** the exact title starts with a model like ZX1, the nearest title starts with ZX12, all other words agree and the crop confirms the final 1 followed by a word break
- **THEN** the screenshot identifies the ZX1 item, not ZX12

#### Scenario: Unproven digit
- **WHEN** the text matches but the crop shows another digit, lacks the word break or cannot establish the printed 1, or another close candidate differs elsewhere
- **THEN** the original ambiguous result and candidates remain unchanged

### Requirement: Added name after a repeated model
When an ambiguous screenshot ties a unique base with its Default version, the matcher SHALL accept the base only if a repeated short model introduces an added name, the complete base passes normal gates on its own and no competing catalog variant explains the suffix. It SHALL NOT discard arbitrary trailing words or replace an accepted result.

#### Scenario: Repeated model corroborates a slip
- **WHEN** the title matches the complete base except for an S read for 5 inside its model, then repeats the correct short model and one custom word, and the base alone wins clearly
- **THEN** the result identifies the base with the base match's scores and retains the original inspection evidence

#### Scenario: Unsupported suffix
- **WHEN** the added text lacks the repeated model, names a catalog variant, conflicts with the model, or leaves the base ambiguous
- **THEN** the original refusal remains unchanged

#### Scenario: Ordinary variant
- **WHEN** the full title already identifies the Default version or another named variant
- **THEN** its original accepted ID and scores remain unchanged
