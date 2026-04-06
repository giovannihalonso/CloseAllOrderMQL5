#property strict
#property description "EA con panel para cerrar posiciones abiertas y ganadoras"

#include <Trade/Trade.mqh>

//==================================================
// Inputs configurables
//==================================================
input int PanelRightOffset = 10;
input int PanelTopOffset = 20;

input int ButtonWidth = 110;
input int ButtonHeight = 24;
input int ButtonSpacing = 6;

input color CloseAllBgColor = clrBlue;
input color CloseWinnersBgColor = clrGreen;
input color ButtonTextColor = clrWhite;
input color ButtonBorderColor = clrWhite;

input int ButtonFontSize = 10;

input string CloseAllText = "Cerrar Todas";
input string CloseWinnersText = "Cerrar Ganadoras";

input bool EnableDoubleClickProtection = true;
input int ClickCooldownMs = 700;

//==================================================
// Constantes de objetos del gráfico
//==================================================
#define BTN_CLOSE_ALL       "BTN_CLOSE_ALL"
#define BTN_CLOSE_WINNERS   "BTN_CLOSE_WINNERS"
#define LABEL_PANEL_TITLE   "LABEL_PANEL_TITLE"

CTrade trade;
bool isProcessingClose = false;
ulong lastClickMs = 0;

//==================================================
// Declaración de funciones
//==================================================
bool   CreateButtons();
void   UpdateButtonsPosition();
void   RemoveButtons();
void   CloseAllOpenPositions();
void   CloseWinningPositions();
bool   IsClickAllowed();
void   LogPositionInfo(const string stage,
                       const ulong ticket,
                       const string symbol,
                       const ENUM_POSITION_TYPE type,
                       const double volume,
                       const double profit);
bool   CreateOrUpdateButton(const string name,
                            const string text,
                            const int x,
                            const int y,
                            const int w,
                            const int h,
                            const color bg,
                            const color txt,
                            const color border);
string PositionTypeToString(const ENUM_POSITION_TYPE type);
int    GetPanelX();

//==================================================
// OnInit: crea panel y deja listo el EA
//==================================================
int OnInit()
{
   lastClickMs = 0;
   isProcessingClose = false;

   if(!CreateButtons())
   {
      Print("Error al crear el panel de cierre.");
      return(INIT_FAILED);
   }

   ChartRedraw(0);
   Print("Panel Cierre creado correctamente.");
   return(INIT_SUCCEEDED);
}

//==================================================
// OnDeinit: limpia todos los objetos del panel
//==================================================
void OnDeinit(const int reason)
{
   RemoveButtons();
   ChartRedraw(0);
   PrintFormat("Panel Cierre eliminado. Razón de deinit: %d", reason);
}

//==================================================
// OnTick: no requiere lógica continua
//==================================================
void OnTick()
{
   // Intencionalmente vacío: el EA funciona por eventos de UI.
}

//==================================================
// OnChartEvent: maneja clics y reajuste visual
//==================================================
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      UpdateButtonsPosition();
      return;
   }

   if(id != CHARTEVENT_OBJECT_CLICK)
      return;

   if(sparam != BTN_CLOSE_ALL && sparam != BTN_CLOSE_WINNERS)
      return;

   if(isProcessingClose)
   {
      Print("Solicitud ignorada: ya hay un proceso de cierre en curso.");
      return;
   }

   if(!IsClickAllowed())
      return;

   isProcessingClose = true;

   if(sparam == BTN_CLOSE_ALL)
      CloseAllOpenPositions();
   else if(sparam == BTN_CLOSE_WINNERS)
      CloseWinningPositions();

   isProcessingClose = false;
}

//==================================================
// Crea o recrea los botones del panel
//==================================================
bool CreateButtons()
{
   RemoveButtons();
   UpdateButtonsPosition();

   int x = GetPanelX();
   int yTitle = PanelTopOffset;
   int yBtn1 = yTitle + 14;
   int yBtn2 = yBtn1 + ButtonHeight + ButtonSpacing;

   // Etiqueta opcional de título
   if(!ObjectCreate(0, LABEL_PANEL_TITLE, OBJ_LABEL, 0, 0, 0))
   {
      PrintFormat("No se pudo crear %s. Error=%d", LABEL_PANEL_TITLE, GetLastError());
      return(false);
   }
   ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_YDISTANCE, yTitle);
   ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_COLOR, ButtonTextColor);
   ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_FONTSIZE, MathMax(ButtonFontSize - 1, 8));
   ObjectSetString(0, LABEL_PANEL_TITLE, OBJPROP_TEXT, "Panel Cierre");

   if(!CreateOrUpdateButton(BTN_CLOSE_ALL,
                            CloseAllText,
                            x,
                            yBtn1,
                            ButtonWidth,
                            ButtonHeight,
                            CloseAllBgColor,
                            ButtonTextColor,
                            ButtonBorderColor))
      return(false);

   if(!CreateOrUpdateButton(BTN_CLOSE_WINNERS,
                            CloseWinnersText,
                            x,
                            yBtn2,
                            ButtonWidth,
                            ButtonHeight,
                            CloseWinnersBgColor,
                            ButtonTextColor,
                            ButtonBorderColor))
      return(false);

   return(true);
}

//==================================================
// Actualiza posiciones cuando cambia el tamaño del gráfico
//==================================================
void UpdateButtonsPosition()
{
   int x = GetPanelX();
   int yTitle = MathMax(PanelTopOffset, 0);
   int yBtn1 = yTitle + 14;
   int yBtn2 = yBtn1 + ButtonHeight + ButtonSpacing;

   if(ObjectFind(0, LABEL_PANEL_TITLE) >= 0)
   {
      ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, LABEL_PANEL_TITLE, OBJPROP_YDISTANCE, yTitle);
   }

   if(ObjectFind(0, BTN_CLOSE_ALL) >= 0)
   {
      ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_YDISTANCE, yBtn1);
      ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_XSIZE, ButtonWidth);
      ObjectSetInteger(0, BTN_CLOSE_ALL, OBJPROP_YSIZE, ButtonHeight);
   }

   if(ObjectFind(0, BTN_CLOSE_WINNERS) >= 0)
   {
      ObjectSetInteger(0, BTN_CLOSE_WINNERS, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, BTN_CLOSE_WINNERS, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, BTN_CLOSE_WINNERS, OBJPROP_YDISTANCE, yBtn2);
      ObjectSetInteger(0, BTN_CLOSE_WINNERS, OBJPROP_XSIZE, ButtonWidth);
      ObjectSetInteger(0, BTN_CLOSE_WINNERS, OBJPROP_YSIZE, ButtonHeight);
   }
}

//==================================================
// Elimina objetos del panel
//==================================================
void RemoveButtons()
{
   ObjectDelete(0, BTN_CLOSE_ALL);
   ObjectDelete(0, BTN_CLOSE_WINNERS);
   ObjectDelete(0, LABEL_PANEL_TITLE);
}

//==================================================
// Cierra todas las posiciones abiertas
//==================================================
void CloseAllOpenPositions()
{
   int total = PositionsTotal();
   if(total <= 0)
   {
      Print("No hay posiciones abiertas para cerrar.");
      return;
   }

   PrintFormat("Iniciando cierre de TODAS las posiciones. Total detectado: %d", total);

   int successCount = 0;
   int failCount = 0;

   for(int i = total - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
      {
         PrintFormat("No se pudo obtener ticket en índice %d. Error=%d", i, GetLastError());
         failCount++;
         continue;
      }

      if(!PositionSelectByTicket(ticket))
      {
         PrintFormat("No se pudo seleccionar posición ticket=%I64u. Error=%d", ticket, GetLastError());
         failCount++;
         continue;
      }

      string symbol = PositionGetString(POSITION_SYMBOL);
      ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double volume = PositionGetDouble(POSITION_VOLUME);
      double profit = PositionGetDouble(POSITION_PROFIT);

      LogPositionInfo("Intento cierre (todas)", ticket, symbol, type, volume, profit);

      ResetLastError();
      bool closed = trade.PositionClose(ticket);
      int err = GetLastError();
      uint retcode = trade.ResultRetcode();
      string retDesc = trade.ResultRetcodeDescription();

      if(closed && (retcode == TRADE_RETCODE_DONE || retcode == TRADE_RETCODE_DONE_PARTIAL || retcode == TRADE_RETCODE_PLACED))
      {
         PrintFormat("Cierre OK | ticket=%I64u símbolo=%s volumen=%.2f profit=%.2f retcode=%u (%s)",
                     ticket, symbol, volume, profit, retcode, retDesc);
         successCount++;
      }
      else
      {
         PrintFormat("Cierre FALLÓ | ticket=%I64u símbolo=%s profit=%.2f err=%d retcode=%u (%s)",
                     ticket, symbol, profit, err, retcode, retDesc);
         failCount++;
      }
   }

   PrintFormat("Finalizó Cerrar Todas. Exitos=%d Fallos=%d", successCount, failCount);
}

//==================================================
// Cierra solo posiciones con profit > 0
//==================================================
void CloseWinningPositions()
{
   int total = PositionsTotal();
   if(total <= 0)
   {
      Print("No hay posiciones ganadoras para cerrar.");
      return;
   }

   PrintFormat("Iniciando cierre de posiciones GANADORAS. Total detectado: %d", total);

   int winnersFound = 0;
   int successCount = 0;
   int failCount = 0;

   for(int i = total - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
      {
         PrintFormat("No se pudo obtener ticket en índice %d. Error=%d", i, GetLastError());
         failCount++;
         continue;
      }

      if(!PositionSelectByTicket(ticket))
      {
         PrintFormat("No se pudo seleccionar posición ticket=%I64u. Error=%d", ticket, GetLastError());
         failCount++;
         continue;
      }

      string symbol = PositionGetString(POSITION_SYMBOL);
      ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double volume = PositionGetDouble(POSITION_VOLUME);
      double profit = PositionGetDouble(POSITION_PROFIT);

      if(profit <= 0.0)
         continue;

      winnersFound++;
      LogPositionInfo("Intento cierre (ganadora)", ticket, symbol, type, volume, profit);

      ResetLastError();
      bool closed = trade.PositionClose(ticket);
      int err = GetLastError();
      uint retcode = trade.ResultRetcode();
      string retDesc = trade.ResultRetcodeDescription();

      if(closed && (retcode == TRADE_RETCODE_DONE || retcode == TRADE_RETCODE_DONE_PARTIAL || retcode == TRADE_RETCODE_PLACED))
      {
         PrintFormat("Cierre OK (ganadora) | ticket=%I64u símbolo=%s volumen=%.2f profit=%.2f retcode=%u (%s)",
                     ticket, symbol, volume, profit, retcode, retDesc);
         successCount++;
      }
      else
      {
         PrintFormat("Cierre FALLÓ (ganadora) | ticket=%I64u símbolo=%s profit=%.2f err=%d retcode=%u (%s)",
                     ticket, symbol, profit, err, retcode, retDesc);
         failCount++;
      }
   }

   if(winnersFound == 0)
   {
      Print("No hay posiciones ganadoras para cerrar.");
      return;
   }

   PrintFormat("Finalizó Cerrar Ganadoras. Encontradas=%d Exitos=%d Fallos=%d",
               winnersFound,
               successCount,
               failCount);
}

//==================================================
// Valida anti doble clic / enfriamiento entre clics
//==================================================
bool IsClickAllowed()
{
   if(!EnableDoubleClickProtection)
      return(true);

   ulong nowMs = GetTickCount64();
   if(lastClickMs > 0 && (nowMs - lastClickMs) < (ulong)MathMax(ClickCooldownMs, 0))
   {
      PrintFormat("Clic ignorado por protección anti-doble clic. Espera mínima=%d ms", ClickCooldownMs);
      return(false);
   }

   lastClickMs = nowMs;
   return(true);
}

//==================================================
// Log uniforme de posiciones antes de cada acción
//==================================================
void LogPositionInfo(const string stage,
                     const ulong ticket,
                     const string symbol,
                     const ENUM_POSITION_TYPE type,
                     const double volume,
                     const double profit)
{
   PrintFormat("%s | ticket=%I64u símbolo=%s tipo=%s volumen=%.2f profit=%.2f",
               stage,
               ticket,
               symbol,
               PositionTypeToString(type),
               volume,
               profit);
}

//==================================================
// Utilidad para crear/actualizar botón
//==================================================
bool CreateOrUpdateButton(const string name,
                          const string text,
                          const int x,
                          const int y,
                          const int w,
                          const int h,
                          const color bg,
                          const color txt,
                          const color border)
{
   if(ObjectFind(0, name) < 0)
   {
      if(!ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0))
      {
         PrintFormat("No se pudo crear botón %s. Error=%d", name, GetLastError());
         return(false);
      }
   }

   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, txt);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, border);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, ButtonFontSize);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, false);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetString(0, name, OBJPROP_TEXT, text);

   return(true);
}

//==================================================
// Calcula la posición X para centrar los botones arriba
//==================================================
int GetPanelX()
{
   long chartWidth = 0;
   if(!ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0, chartWidth))
      return(MathMax(PanelRightOffset, 0));

   int centeredX = (int)((chartWidth - ButtonWidth) / 2);
   centeredX += MathMax(PanelRightOffset, 0);

   return(MathMax(centeredX, 0));
}

//==================================================
// Traduce tipo de posición a texto
//==================================================
string PositionTypeToString(const ENUM_POSITION_TYPE type)
{
   switch(type)
   {
      case POSITION_TYPE_BUY:
         return("BUY");
      case POSITION_TYPE_SELL:
         return("SELL");
      default:
         return("UNKNOWN");
   }
}
