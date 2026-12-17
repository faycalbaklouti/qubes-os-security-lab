REPLACE "The PF also keeps the filters of a VF when the VF is reset." WITH "The PF also keeps a VF's filters across reset." because the shorter wording preserves the reset condition.
DELETE "The Assisted-by lines below name each model and its part." because the lines immediately below already give each model and its role.
REPLACE "Patch 1 removes the filters of a VF when the VF is reset" WITH "Patch 1 removes a VF's filters on reset" because the second reference to the VF is redundant.
DELETE "Three questions:" because the three questions already form a separate list.
DELETE "After patch 2 a VF gets an entry of its own for an address that another pool uses, as before v4.18." because the patch summary already explains the separate entries and the pre-v4.18 behaviour.
DELETE "The emulated 82576 delivers such a frame to both pools." because the paragraph below the results table already states this explicitly.
