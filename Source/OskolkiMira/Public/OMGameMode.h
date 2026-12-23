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
protected:
    virtual void BeginPlay() override;
};