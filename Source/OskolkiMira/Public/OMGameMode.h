#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "OMGameMode.generated.h"

UCLASS()
class OSKOLKIMIRA_API AOMGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AOMGameMode();
    virtual void Tick(float DeltaSeconds) override;
private:
    int32 Wood = 24;
    int32 Stone = 0;
    int32 Food = 24;
    int32 Crystals = 0;
    int32 Population = 3;
    float EconomyAccumulator = 0.f;
protected:
    virtual void BeginPlay() override;
};