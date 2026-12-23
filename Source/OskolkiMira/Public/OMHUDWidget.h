#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "OMHUDWidget.generated.h"

class UTextBlock;

UCLASS()
class OSKOLKIMIRA_API UOMHUDWidget : public UUserWidget
{
    GENERATED_BODY()
public:
    virtual void NativeConstruct() override;
    UFUNCTION(BlueprintCallable, Category="HUD")
    void SetResources(int32 Wood, int32 Stone, int32 Food, int32 Crystals, int32 Population);

private:
    UPROPERTY()
    UTextBlock* ResourceText = nullptr;

    UFUNCTION()
    void OnSawmillClicked();
    UFUNCTION()
    void OnQuarryClicked();
    UFUNCTION()
    void OnFarmClicked();
    UFUNCTION()
    void OnRotateClicked();
    UFUNCTION()
    void OnConfirmClicked();
    UFUNCTION()
    void OnCancelClicked();
};