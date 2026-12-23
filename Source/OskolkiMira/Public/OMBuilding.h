#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "OMBuilding.generated.h"

UENUM(BlueprintType)
enum class EOMBuildingType : uint8
{
    Sawmill, Quarry, Farm, House, Dock, Lighthouse
};

UCLASS()
class OSKOLKIMIRA_API AOMBuilding : public AActor
{
    GENERATED_BODY()
public:
    AOMBuilding();
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Building")
    EOMBuildingType BuildingType = EOMBuildingType::Sawmill;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Production")
    int32 ProductionAmount = 2;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Production")
    float ProductionInterval = 10.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Production")
    int32 StorageCapacity = 50;
    UPROPERTY(BlueprintReadOnly, Category="Production")
    int32 StoredOutput = 0;
    UPROPERTY(BlueprintReadOnly, Category="Production")
    float ProductionProgress = 0.f;
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category="Building")
    bool bIsPreview = false;
    void SetPreviewValidity(bool bValid);
    void ConfirmPlacement();
protected:
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
private:
    UPROPERTY()
    UStaticMeshComponent* Visual = nullptr;
    UPROPERTY()
    UMaterialInstanceDynamic* DynamicMaterial = nullptr;
};