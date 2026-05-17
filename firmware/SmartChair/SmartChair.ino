/*
 * SmartChair ESP32 DevKit V1 Firmware
 * 4 Sensors: Back Top, Back Bottom, Seat L, Seat R
 * Buzzer Control
 */

#include <WiFi.h>
#include <WebSocketsServer.h>

// PIN ASSIGNMENTS (ESP32 DevKit V1)
const int PIN_SEAT_L    = 26;
const int PIN_SEAT_R    = 27;
const int PIN_BACK_TOP  = 13;
const int PIN_BACK_BOT  = 14;
const int PIN_HEART     = 32; // Analog
const int PIN_LED       = 2;  // Built-in LED
const int PIN_BUZZER    = 25; // Buzzer Pin

// Hit Counters (reset every T milliseconds)
volatile int hitSeatL = 0, hitSeatR = 0;
volatile int hitBackTop = 0, hitBackBot = 0;

// Hardware Interrupt Service Routines (ISRs) for instant detection
void IRAM_ATTR isrSeatL() { hitSeatL++; }
void IRAM_ATTR isrSeatR() { hitSeatR++; }
void IRAM_ATTR isrBackTop() { hitBackTop++; }
void IRAM_ATTR isrBackBot() { hitBackBot++; }

// Timing
unsigned long windowStart = 0;
int windowT = 200; // Lowered from 500ms to 200ms for MUCH faster real-time response

// Heart Rate
int lastHeartRaw = 0;
unsigned long lastBeatTime = 0;
unsigned long lastHeartSample = 0;
int bpm = 0;
long heartSum = 0;
int heartCount = 0;
int heartAvg = 0;
bool beatDetected = false;

// LED
unsigned long ledOnAt = 0;
bool ledIsOn = false;

WebSocketsServer webSocket = WebSocketsServer(81);

void webSocketEvent(uint8_t num, WStype_t type, uint8_t * payload, size_t length) {
  if (type == WStype_CONNECTED) {
    Serial.printf("[%d] Connected\n", num);
  } else if (type == WStype_DISCONNECTED) {
    Serial.printf("[%d] Disconnected\n", num);
  } else if (type == WStype_TEXT) {
    String msg = String((char*)payload);
    if (msg.startsWith("T:")) {
      int newT = msg.substring(2).toInt();
      if (newT >= 50 && newT <= 5000) {
        windowT = newT;
        Serial.printf("Window T updated to %dms\n", windowT);
      }
    } else if (msg == "BUZZ:1") {
      tone(PIN_BUZZER, 1000); // 1000 Hz tone for passive buzzer
      Serial.println("Buzzer ON");
    } else if (msg == "BUZZ:0") {
      noTone(PIN_BUZZER);
      Serial.println("Buzzer OFF");
    }
  }
}

void sendData() {
  int movement = (hitSeatL || hitSeatR || hitBackTop || hitBackBot) ? 1 : 0;
  unsigned long ts = millis();

  char json[512];
  sprintf(json, "{\"movement\":%d,\"vibration\":%d,\"heartrate\":%d,\"seat\":{\"l\":%d,\"r\":%d},\"back\":{\"top\":%d,\"bottom\":%d},\"window\":%d,\"timestamp\":%lu}",
          movement, movement, bpm, hitSeatL, hitSeatR, hitBackTop, hitBackBot, windowT, ts);

  webSocket.broadcastTXT(json);

  Serial.printf("S:[%d,%d] B:[%d,%d] BPM:%d T:%dms\n",
                hitSeatL, hitSeatR, hitBackTop, hitBackBot, bpm, windowT);

  // Reset counters after sending
  hitSeatL = 0; hitSeatR = 0;
  hitBackTop = 0; hitBackBot = 0;
}

void setup() {
  Serial.begin(115200);

  pinMode(PIN_SEAT_L, INPUT);
  pinMode(PIN_SEAT_R, INPUT);
  pinMode(PIN_BACK_TOP, INPUT);
  pinMode(PIN_BACK_BOT, INPUT);
  
  // Attach hardware interrupts so we NEVER miss a vibration, even when busy
  attachInterrupt(digitalPinToInterrupt(PIN_SEAT_L), isrSeatL, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_SEAT_R), isrSeatR, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_BACK_TOP), isrBackTop, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_BACK_BOT), isrBackBot, RISING);

  pinMode(PIN_HEART, INPUT);
  pinMode(PIN_LED, OUTPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  noTone(PIN_BUZZER);

  WiFi.softAP("SmartChair_DevKit", "12345678");

  webSocket.begin();
  webSocket.onEvent(webSocketEvent);

  Serial.println("\n--- SmartChair DevKit V1 Ready ---");
  Serial.printf("SSID: SmartChair_DevKit | IP: 192.168.4.1 | Window: %dms\n", windowT);

  windowStart = millis();
}

void loop() {
  webSocket.loop();

  // Note: We no longer manually poll digitalRead() for vibration sensors here!
  // The Hardware Interrupts (ISRs) handle them instantly in the background.

  if (millis() - lastHeartSample >= 10) {
    lastHeartSample = millis();
    int heartRaw = analogRead(PIN_HEART);
    unsigned long now = millis();

    heartSum += heartRaw;
    heartCount++;
    if (heartCount >= 50) {
      heartAvg = heartSum / heartCount;
      heartSum = 0;
      heartCount = 0;
    }

    if (heartAvg > 0) {
      if (heartRaw > (heartAvg + 10) && !beatDetected) {
        beatDetected = true;
        unsigned long duration = now - lastBeatTime;
        if (duration > 300 && duration < 1500) {
          bpm = 60000 / duration;
        }
        lastBeatTime = now;
      }
      if (heartRaw < heartAvg) {
        beatDetected = false;
      }
    }

    if (now - lastBeatTime > 3000) {
      bpm = 0;
    }

    lastHeartRaw = heartRaw;
  }

  if (millis() - windowStart >= (unsigned long)windowT) {
    windowStart = millis();
    sendData();

    digitalWrite(PIN_LED, HIGH);
    ledOnAt = millis();
    ledIsOn = true;
  }

  if (ledIsOn && (millis() - ledOnAt >= 20)) {
    digitalWrite(PIN_LED, LOW);
    ledIsOn = false;
  }
}
