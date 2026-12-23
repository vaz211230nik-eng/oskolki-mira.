#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "OMWorldGenerator.generated.h"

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
    void AddPrimitive(const TCHAR* MeshPath, const FVector& Location, const FVector& Scale, const FRotator& Rotation, const FLinearColor& Tint);
    void BuildIsland(const FVector& Center, float Radius, int32 TreeCount, int32 Seed);
};