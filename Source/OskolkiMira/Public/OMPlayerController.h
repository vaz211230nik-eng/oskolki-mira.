#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "OMPlayerController.generated.h"

class AOMCameraPawn;
class AOMBuilding;
class UOMHUDWidget;
enum class EOMBuildingType : uint8;

UCLASS()
class OSKOLKIMIRA_API AOMPlayerController : public APlayerController
{
    GENERATED_BODY()
public:
    AOMPlayerController();
    virtual void PlayerTick(float DeltaSeconds) override;
    virtual void SetupInputComponent() override;
    UFUNCTION(BlueprintCallable, Category="Building")
    void BeginBuildingPlacement(TSubclassOf<AOMBuilding> BuildingClass);
    UFUNCTION(BlueprintCallable, Category="Building")
    void BeginBuildingPlacementByType(EOMBuildingType BuildingType);
    UFUNCTION(BlueprintCallable, Category="Building")
    void RotatePlacement(float Degrees = 15.f);
    UFUNCTION(BlueprintCallable, Category="Building")
    void ConfirmBuildingPlacement();
    UFUNCTION(BlueprintCallable, Category="Building")
    void CancelBuildingPlacement();
    void UpdateResourceHUD(int32 Wood, int32 Stone, int32 Food, int32 Crystals, int32 Population);
protected:
    virtual void BeginPlay() override;
private:
    void UpdatePlacementPreview();
    void HandleTouchPressed(const ETouchIndex::Type Finger, const FVector Location);
    void HandleTouchReleased(const ETouchIndex::Type Finger, const FVector Location);
    void HandleTouchMoved(const ETouchIndex::Type Finger, const FVector Location);
    UPROPERTY()
    AOMCameraPawn* CameraPawn = nullptr;
    UPROPERTY()
    UOMHUDWidget* HUDWidget = nullptr;
    UPROPERTY()
    AOMBuilding* PlacementPreview = nullptr;
    TSubclassOf<AOMBuilding> ActiveBuildingClass;
    FVector2D TouchPositions[2];
    bool bFingerDown[2] = {false, false};
    FVector2D LastMidpoint = FVector2D::ZeroVector;
    float LastPinchDistance = 0.f;
    bool bPlacementValid = false;
    bool bGestureMoved = false;
};