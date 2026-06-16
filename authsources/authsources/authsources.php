<?php
$config = array(
    "admin" => array(
        "core:AdminPassword",
    ),
    "example-userpass" => array(
        "exampleauth:UserPass",
        "user_wavecom:wavecom_pass" => array(
            "uid" => array("user_wavecom"),
            "eduPersonAffiliation" => array("users"),
            "email" => "user_wavecom@wavecom.local",
        ),
    ),
);
