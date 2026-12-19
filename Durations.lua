local _,addon=...
-- Learn only full durations reported by the player's readable auras.
-- Never treat the time left on a weapon enchant as its full duration.
addon.durations={}
function addon.rememberDuration(id,duration)
    if id>0 and type(duration)=="number" and duration>0 and duration<math.huge then
        addon.durations[id]=duration
    end
end
