local ToutLeTemps = true
local QueVoiture  = false
local QuePieton   = true
local Jamais      = false


Citizen.CreateThread(function()
  while true do
  	local Joueur = PlayerPedId()
  	local VoitureJoueur = IsPedInAnyVehicle(Joueur, true)

  	if not IsEntityDead(Joueur) then
    	Wait(0)

  		if ToutLeTemps then
    		if not VoitureJoueur then
    			DisplayRadar(false)
    		else
    			DisplayRadar(false)
    		end
    	end

    	if QuePieton then
    		if not VoitureJoueur then
    			DisplayRadar(false)
    		else
    			DisplayRadar(true)
    		end
    	end

    	if QueVoiture then
    	
    		if not VoitureJoueur then
    			DisplayRadar(true)
    		else
    			DisplayRadar(false)
    		end
    	end

    	if Jamais then
    		if not VoitureJoueur then
    			DisplayRadar(true)
    		else
    			DisplayRadar(true)
    		end
    	end
    else
    	Wait(500)
    end
    
  end
end)