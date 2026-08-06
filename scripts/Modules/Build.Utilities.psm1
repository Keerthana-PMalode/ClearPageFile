function Remove-BuildArtifacts {

    param(
        [string[]]$Paths
    )

    foreach($Path in $Paths){

        if(Test-Path $Path){

            Remove-Item `
                $Path `
                -Recurse `
                -Force
        }
    }
}


Export-ModuleMember -Function *