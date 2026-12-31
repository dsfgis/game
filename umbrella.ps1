# Eight pairs of right triangles form a scalloped orange-and-cream parasol.
function Umbrella([double]$x,[double]$z,$stripes=@('ff8532','fff2bf')) {
    Detail UmbrellaPole $x 6 $z .45 12 .45 'e3a360'
    for($i=0;$i -lt 8;$i++) {
        $yaw=45*$i
        $a=$yaw*[Math]::PI/180
        $cloth=$stripes[$i%$stripes.Count]
        # Each wedge rises toward its wide vertical face. Rotate adjacent halves
        # onto the plane from the canopy apex to the midpoint of the outer edge.
        foreach($sign in -1,1) {
            $radius=6.5; $run=$radius*[Math]::Cos([Math]::PI/8)
            $half=$radius*[Math]::Sin([Math]::PI/8); $drop=2.8
            $length=[Math]::Sqrt($run*$run+$drop*$drop)
            $tx=[Math]::Cos($a); $tz=-[Math]::Sin($a)
            $rx=[Math]::Sin($a); $rz=[Math]::Cos($a)
            $ux=-$rx*$run/$length; $uy=$drop/$length; $uz=-$rz*$run/$length
            $vx=-$sign*$tx; $vz=-$sign*$tz
            $cx=$x+$rx*$run/2+$sign*$tx*$half/2
            $cz=$z+$rz*$run/2+$sign*$tz*$half/2
            $wedge=Block CanopyPanel $cx 11.6 $cz .22 $length $half $cloth 272 'WedgePart'
            $frame=$wedge.SelectSingleNode('Properties/CoordinateFrame')
            $axes=@(($uy*$vz),$ux,$vx,($uz*$vx-$ux*$vz),$uy,0,(-$uy*$vx),$uz,$vz)
            $nodes=$frame.SelectNodes('*[starts-with(name(),"R")]')
            for($k=0;$k -lt 9;$k++) {$nodes[$k].InnerText=[Xml.XmlConvert]::ToString([double]$axes[$k])}
        }
    }
    Detail Finial $x 13.2 $z .65 .8 .65 'df7340'
}

