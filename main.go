package main

import (
	"fmt"
	"gopkg.in/yaml.v3"
)

type Config struct {
	Name string `yaml:"name"`
}

func main() {
	data := `name: demo`
	var cfg Config
	yaml.Unmarshal([]byte(data), &cfg)
	fmt.Println("Config loaded:", cfg.Name)
}
