package main

import (
	"database/sql"
	"encoding/json"
	"fmt"
	"io/ioutil"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	_ "github.com/go-sql-driver/mysql"
)

const dbURI = "root:root@tcp(127.0.0.1:3306)/db_vision_history"

type FaceRecord struct {
	ID        int    `json:"id"`
	ImageName string `json:"image_name"`
	Age       int    `json:"age"`
	Gender    string `json:"gender"`
	Emotion   string `json:"emotion"`
	Glasses   bool   `json:"glasses"`
}

type QueryResponse struct {
	Valid   bool         `json:"valid"`
	Message string       `json:"message"`
	Data    []FaceRecord `json:"data"`
}

func handleUploadFaces(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	os.MkdirAll("images", os.ModePerm)

	db, err := sql.Open("mysql", dbURI)
	if err != nil {
		return
	}
	defer db.Close()

	file, header, err := r.FormFile("image")
	if err != nil {
		return
	}
	defer file.Close()

	filename := filepath.Base(header.Filename)
	out, _ := os.Create(filepath.Join("images", filename))
	defer out.Close()

	bytes, _ := ioutil.ReadAll(file)
	out.Write(bytes)

	// Recibir los datos exactos de la IA del navegador
	age, _ := strconv.Atoi(r.FormValue("age"))
	glasses := r.FormValue("glasses") == "true"

	data := FaceRecord{
		ImageName: filename,
		Age:       age,
		Gender:    r.FormValue("gender"),
		Emotion:   r.FormValue("emotion"),
		Glasses:   glasses,
	}

	db.Exec("INSERT INTO faces (image_name, age, gender, emotion, glasses) VALUES (?, ?, ?, ?, ?)", data.ImageName, data.Age, data.Gender, data.Emotion, data.Glasses)
	json.NewEncoder(w).Encode(data)
}

func handleValidateQuery(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	queryOrigin := r.URL.Query().Get("q")
	queryLower := strings.ToLower(queryOrigin)

	db, err := sql.Open("mysql", dbURI)
	if err != nil {
		return
	}
	defer db.Close()

	if !strings.HasPrefix(queryLower, "find faces where") {
		msg := "⚠️ Error sintáctico: iniciar con 'FIND faces WHERE'."
		db.Exec("INSERT INTO query_history (query_text, is_valid, status_message) VALUES (?, ?, ?)", queryOrigin, false, msg)
		json.NewEncoder(w).Encode(QueryResponse{Valid: false, Message: msg})
		return
	}

	sqlQuery := strings.Replace(queryOrigin, "FIND faces WHERE", "SELECT id, image_name, age, gender, emotion, glasses FROM faces WHERE", 1)
	sqlQuery = strings.ReplaceAll(sqlQuery, "\"", "'")

	rows, err := db.Query(sqlQuery)
	if err != nil {
		return
	}
	defer rows.Close()

	var resultados []FaceRecord
	for rows.Next() {
		var f FaceRecord
		rows.Scan(&f.ID, &f.ImageName, &f.Age, &f.Gender, &f.Emotion, &f.Glasses)
		resultados = append(resultados, f)
	}

	msgExito := "✅ Consulta válida."
	db.Exec("INSERT INTO query_history (query_text, is_valid, status_message) VALUES (?, ?, ?)", queryOrigin, true, msgExito)

	json.NewEncoder(w).Encode(QueryResponse{Valid: true, Message: msgExito, Data: resultados})
}

func main() {
	http.Handle("/", http.FileServer(http.Dir(".")))
	http.Handle("/images/", http.StripPrefix("/images/", http.FileServer(http.Dir("images"))))

	http.HandleFunc("/submit_faces", handleUploadFaces)
	http.HandleFunc("/validate_query", handleValidateQuery)

	fmt.Println("Sistemas visuales en línea, señor. Puerto 8080.")
	log.Fatal(http.ListenAndServe(":8080", nil))
}
