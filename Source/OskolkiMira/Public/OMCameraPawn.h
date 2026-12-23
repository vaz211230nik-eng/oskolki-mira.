#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "OMCameraPawn.generated.h"

class USpringArmComponent;
class UCameraComponent;

UCLASS()
class OSKOLKIMIRA_API AOMCameraPawn : public APawn
{
    GENERATED_BODY()
public:
    AOMCameraPawn();
    virtual void Tick(float DeltaSeconds) override;
    void PanCamera(const FVector2D& Delta);
    void OrbitCamera(const FVector2D& Delta);
    void ZoomCamera(float Amount);
protected:
    virtual void BeginPlay() override;
private:
    UPROPERTY(VisibleAnywhere)
    USceneComponent* SceneRoot;
    UPROPERTY(VisibleAnywhere)
    USpringArmComponent* Boom;
    UPROPERTY(VisibleAnywhere)
    UCameraComponent* Camera;
    float OrbitYaw = -35.f;
    float OrbitPitch = -48.f;
    float ZoomDistance = 1500.f;
};