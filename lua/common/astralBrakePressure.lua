-- Estimated front and rear line pressures in bar at full service pedal.
return function(data)
  local brakes = data.components.brakes
  local force, bias = data.variables["$maxPressure"], data.variables["$brakeBias"]
  if not (brakes and force and bias) then return 0, 0 end
  local pressure = brakes.referencePressureBar * force.val
  return pressure * bias.val * (brakes.multiplierMC_F or 0),
         pressure * (1 - bias.val) * (brakes.multiplierMC_R or 0)
end
