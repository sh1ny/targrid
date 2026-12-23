# Spec Delta

## MODIFIED Requirements

### Requirement: Full-client recognition finds every inspection
For a full-client frame without the screenshot policy, the job SHALL report every correlation peak with a score of at least .82. A peak SHALL win its plateau: of 8-neighbours with an equal score, the earliest in raster order wins. Peaks SHALL be visited by score descending, then y ascending, then x ascending, and each accepted peak SHALL suppress any later peak whose top-left is less than one template width and height from it. Each kept peak SHALL get its own title read.

#### Scenario: Two inspection windows
- **WHEN** a synthetic full-client frame contains two non-overlapping marker copies
- **THEN** the job returns two evidence entries in score order, each with its own title text

#### Scenario: Overlapping peaks
- **WHEN** two peaks at or above .82 lie within one template width and height of each other
- **THEN** only the higher-scoring peak is reported

#### Scenario: No inspection on screen
- **WHEN** no correlation score in the full-client frame reaches .82
- **THEN** the job returns an empty evidence list with the best score observed, not a failure
