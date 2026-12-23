#include "OMCameraPawn.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"

AOMCameraPawn::AOMCameraPawn()
{
    PrimaryActorTick.bCanEverTick = true;
    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
    SetRootComponent(SceneRoot);
    Boom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    Boom->SetupAttachment(SceneRoot);
    Boom->TargetArmLength = ZoomDistance;
    Boom->bDoCollisionTest = false;
    Boom->bEnableCameraLag = true;
    Boom->CameraLagSpeed = 8.f;
    Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
    Camera->SetupAttachment(Boom, USpringArmComponent::SocketName);
    Camera->SetFieldOfView(55.f);
}

void AOMCameraPawn::BeginPlay()
{
    Super::BeginPlay();
    Boom->TargetArmLength = ZoomDistance;
    Boom->SetRelativeRotation(FRotator(OrbitPitch, OrbitYaw, 0.f));
}

void AOMCameraPawn::Tick(float DeltaSeconds) { Super::Tick(DeltaSeconds); }

void AOMCameraPawn::PanCamera(const FVector2D& Delta)
{
    const FRotator YawRotation(0.f, OrbitYaw, 0.f);
    const FVector Right = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::Y);
    const FVector Forward = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::X);
    AddActorWorldOffset((-Right * Delta.X + Forward * Delta.Y) * (ZoomDistance * 0.0012f), true);
}

void AOMCameraPawn::OrbitCamera(const FVector2D& Delta)
{
    OrbitYaw = FMath::UnwindDegrees(OrbitYaw + Delta.X * 0.22f);
    OrbitPitch = FMath::Clamp(OrbitPitch + Delta.Y * 0.18f, -72.f, -25.f);
    Boom->SetRelativeRotation(FRotator(OrbitPitch, OrbitYaw, 0.f));
}

void AOMCameraPawn::ZoomCamera(float Amount)
{
    ZoomDistance = FMath::Clamp(ZoomDistance + Amount, 700.f, 2600.f);
    Boom->TargetArmLength = ZoomDistance;
}