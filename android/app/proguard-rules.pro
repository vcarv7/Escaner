# Reglas de R8 para el release de SIGA.
#
# Flutter inyecta sus propias reglas de ProGuard/ R8 al compilar, así que este
# archivo puede quedarse vacío. Existe porque `android/app/build.gradle.kts` lo
# referencia en `proguardFiles` y un checkout limpio (CI) necesita que esté
# presente: sin él, R8 falla antes de generar la APK.
#
# Si en el futuro se agrega una librería que use reflexión y R8 la elimine,
# sus reglas `-keep` van aquí.
