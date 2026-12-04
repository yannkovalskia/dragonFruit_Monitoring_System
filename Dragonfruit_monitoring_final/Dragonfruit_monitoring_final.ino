
#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <FirebaseClient.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <DHT.h>

// ===== WIFI =====
const char* ssid1 = "SCP-129";
const char* pass1 = "Rayyan210138";

const char* ssid2 = "POCONG X7 PRO";
const char* pass2 = "RayyanSigma";

// ===== FIREBASE =====
#define API_KEY "AIzaSyDQzZEwVAclHKPoyXdgSY8nPahsyYQj_Jo"
#define USER_EMAIL "rayyan140108@gmail.com"
#define USER_PASSWORD "Rayyan210138"
#define DATABASE_URL "https://monitoring-buah-naga-default-rtdb.asia-southeast1.firebasedatabase.app/"

// ===== SENSOR =====
#define DHT_PIN 4
#define DHT_TYPE DHT22
#define LDR_PIN 26
#define SOIL_PIN 35
#define IR_PIN 27

Adafruit_SSD1306 display(128, 64, &Wire, -1);
DHT dht(DHT_PIN, DHT_TYPE);

WiFiClientSecure ssl_client;
using AsyncClient = AsyncClientClass;
AsyncClient aClient(ssl_client);

UserAuth user_auth(API_KEY, USER_EMAIL, USER_PASSWORD);
FirebaseApp app;
RealtimeDatabase Database;

unsigned long lastSend = 0;
const unsigned long sendInterval = 5000;

// ===== WIFI CONNECT =====
bool connectToWiFi(const char* ssid, const char* password) {
  WiFi.begin(ssid, password);

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    attempts++;
  }

  return WiFi.status() == WL_CONNECTED;
}

void setup() {
  Serial.begin(115200);

  WiFi.mode(WIFI_STA);
  Serial.println("Connecting to WiFi rumah...");
  bool connected = connectToWiFi(ssid1, pass1);

  if (!connected) {
    Serial.println("\nWiFi rumah gagal, mencoba hotspot...");
    WiFi.disconnect();
    connected = connectToWiFi(ssid2, pass2);
  }

  if (connected) {
    Serial.println("\nWiFi connected!");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("\nWiFi gagal terhubung.");
  }

  Wire.begin(21, 22);
  dht.begin();

  pinMode(LDR_PIN, INPUT);
  pinMode(IR_PIN, INPUT);
  analogReadResolution(12);

  if (!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {
    Serial.println("OLED gagal!");
    while (true) delay(100);
  }

  ssl_client.setInsecure();

  initializeApp(aClient, app, getAuth(user_auth));
  app.getApp<RealtimeDatabase>(Database);
  Database.url(DATABASE_URL);

  Serial.println("Setup selesai.");
}

void loop() {
  app.loop();

  float suhu = dht.readTemperature();
  float humidity = dht.readHumidity();

  int cahaya = digitalRead(LDR_PIN);
  int tanah = analogRead(SOIL_PIN);
  int ir = digitalRead(IR_PIN);

  bool terang = (cahaya == LOW);
  bool objek = (ir == LOW);

  // ===== OLED =====
  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);
  display.setCursor(0, 0);

  display.println("DRAGON FRUIT MONITOR");
  display.println("--------------------");

  if (!isnan(suhu) && !isnan(humidity)) {
    display.printf("Suhu: %.1f C\n", suhu);
    display.printf("Udara: %.1f %%\n", humidity);
  } else {
    display.println("DHT22 Error");
  }

  display.printf("LDR: %s\n", terang ? "Terang" : "Gelap");
  display.printf("Tanah: %d\n", tanah);
  display.printf("IR: %s\n", objek ? "Objek" : "Clear");

  display.display();

  // ===== SERIAL =====
  Serial.printf(
    "Suhu: %.1f C | RH: %.1f%% | LDR: %d | Soil: %d | IR: %d\n",
    suhu, humidity, cahaya, tanah, ir
  );

  // ===== FIREBASE =====
  if (app.ready() && millis() - lastSend >= sendInterval) {
    lastSend = millis();

    if (!isnan(suhu) && !isnan(humidity)) {
      Database.set<float>(aClient, "/monitoring/suhu", suhu);
      Database.set<float>(aClient, "/monitoring/kelembapanUdara", humidity);
    }

    Database.set<int>(aClient, "/monitoring/ldr", cahaya);
    Database.set<int>(aClient, "/monitoring/soilMoisture", tanah);
    Database.set<int>(aClient, "/monitoring/ir", ir);

    Serial.println("Data sensor dikirim ke Firebase.");
  }

  delay(500);
}
