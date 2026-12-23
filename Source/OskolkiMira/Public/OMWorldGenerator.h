#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "OMWorldGenerator.generated.h"

class UDirectionalLightComponent;
class USkyLightComponent;
class UExponentialHeightFogComponent;

UCLASS()
class OSKOLKIMIRA_API AOMWorldGenerator : public AActor
{
    GENERATED_BODY()
public:
    AOMWorldGenerator();
protected:
    virtual void BeginPlay() override;
private:
    UPROPERTY()
    USceneComponent* SceneRoot = nullptr;

    UPROPERTY()
    UDirectionalLightComponent* SunLight = nullptr;

    UPROPERTY()
    USkyLightComponent* AmbientLight = nullptr;

    UPROPERTY()
    UExponentialHeightFogComponent* AtmosphereFog = nullptr;

    void AddPrimitive(const TCHAR* MeshPath, const FVector& Location, const FVector& Scale, const FRotator& Rotation, const FLinearColor& Tint);
    void BuildIsland(const FVector& Center, float Radius, int32 TreeCount, int32 Seed);
};
