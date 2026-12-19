#include <sourcemod>
#include <cstrike>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "3.0.1"

public Plugin myinfo =
{
	name = "[CS:S] mp_halftime",
	author = "GabenNewell (Bad Kitty)",
	description = "Determines whether the match switches sides in a halftime event.",
	version = PLUGIN_VERSION,
	url = "https://forums.alliedmods.net/showthread.php?t=241716"
};

ConVar g_cvHalftime;
ConVar g_cvMaxRounds;
ConVar g_cvStartMoney;

bool g_bSwapped;
bool g_bHasAccount;
bool g_bHasArmor;
bool g_bHasHelmet;
bool g_bHasDefuser;

public void OnPluginStart()
{
	if (GetEngineVersion() != Engine_CSS)
	{
		SetFailState("This plugin is only for Counter-Strike: Source.");
	}

	g_cvHalftime = CreateConVar("mp_halftime", "0", "Determines whether the match switches sides in a halftime event.", FCVAR_NONE, true, 0.0, true, 1.0);
	g_cvMaxRounds = FindConVar("mp_maxrounds");
	g_cvStartMoney = FindConVar("mp_startmoney");

	g_bHasAccount = (FindSendPropInfo("CCSPlayer", "m_iAccount") > 0);
	g_bHasArmor = (FindSendPropInfo("CCSPlayer", "m_ArmorValue") > 0);
	g_bHasHelmet = (FindSendPropInfo("CCSPlayer", "m_bHasHelmet") > 0);
	g_bHasDefuser = (FindSendPropInfo("CCSPlayer", "m_bHasDefuser") > 0);

	g_bSwapped = false;

	HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
}

public void OnMapStart()
{
	g_bSwapped = false;
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	if (g_bSwapped || !g_cvHalftime.BoolValue)
	{
		return;
	}

	if (!IsHalftime())
	{
		return;
	}

	g_bSwapped = true;
	DoHalftime();
}

bool IsHalftime()
{
	int maxRounds = g_cvMaxRounds ? g_cvMaxRounds.IntValue : 0;
	if (maxRounds > 0)
	{
		int totalScore = CS_GetTeamScore(CS_TEAM_T) + CS_GetTeamScore(CS_TEAM_CT);
		if (totalScore >= (maxRounds / 2))
		{
			return true;
		}
	}

	int timeLimit = 0;
	int timeLeft = 0;
	if (GetMapTimeLimit(timeLimit) && timeLimit > 0 && GetMapTimeLeft(timeLeft))
	{
		if (timeLeft > 0 && timeLeft <= (timeLimit / 2))
		{
			return true;
		}
	}

	return false;
}

void RemovePlayerWeapons(int client)
{
	int size = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");
	for (int i = size - 1; i >= 0; i--)
	{
		int weapon = GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i);
		if (weapon > 0 && IsValidEntity(weapon))
		{
			RemovePlayerItem(client, weapon);
			AcceptEntityInput(weapon, "Kill");
		}
	}
}

void DoHalftime()
{
	int tScore = CS_GetTeamScore(CS_TEAM_T);
	int ctScore = CS_GetTeamScore(CS_TEAM_CT);

	SetTeamScore(CS_TEAM_T, ctScore);
	SetTeamScore(CS_TEAM_CT, tScore);
	CS_SetTeamScore(CS_TEAM_T, ctScore);
	CS_SetTeamScore(CS_TEAM_CT, tScore);

	int startMoney = (g_cvStartMoney && g_cvStartMoney.IntValue > 0) ? g_cvStartMoney.IntValue : 800;

	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client))
		{
			continue;
		}

		int team = GetClientTeam(client);
		if (team != CS_TEAM_T && team != CS_TEAM_CT)
		{
			continue;
		}

		// CS:S keeps the previous round loadout for survivors and CS_RespawnPlayer
		// does not clear it, so strip weapons before swapping and respawning.
		RemovePlayerWeapons(client);

		if (team == CS_TEAM_T)
		{
			CS_SwitchTeam(client, CS_TEAM_CT);
		}
		else
		{
			CS_SwitchTeam(client, CS_TEAM_T);
		}

		CS_RespawnPlayer(client);

		if (g_bHasAccount)
		{
			SetEntProp(client, Prop_Send, "m_iAccount", startMoney);
		}
		if (g_bHasArmor)
		{
			SetEntProp(client, Prop_Send, "m_ArmorValue", 0);
		}
		if (g_bHasHelmet)
		{
			SetEntProp(client, Prop_Send, "m_bHasHelmet", 0);
		}
		if (g_bHasDefuser)
		{
			SetEntProp(client, Prop_Send, "m_bHasDefuser", 0);
		}
	}

	LogMessage("[mp_halftime] Halftime swap: T %d <-> CT %d", tScore, ctScore);
}
